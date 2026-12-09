#!/usr/bin/env python3
"""Atomically converge Orca profile settings (mobile mode, default runtime host) in SQLite."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import sqlite3
import sys
import time


REVISION_TABLES = (
    "profile_state_documents",
    "profile_state_automation_runs",
    "profile_state_automation_runs_meta",
    "profile_state_document_parts_meta",
)


def compute_sha256(text: str) -> str:
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def load_verified_settings(con: sqlite3.Connection, db_path: Path) -> tuple[dict | None, str | None]:
    row = con.execute(
        "SELECT payload, domain_version, revision, content_hash "
        "FROM profile_state_documents WHERE domain = 'settings'"
    ).fetchone()
    if row is None:
        return None, None
    payload, _domain_version, _revision, content_hash = row
    if not isinstance(payload, str) or not isinstance(content_hash, str):
        raise ValueError(f"{db_path}: invalid settings row field types")
    actual_hash = compute_sha256(payload)
    if actual_hash != content_hash:
        raise ValueError(
            f"{db_path}: settings content_hash mismatch ({actual_hash} != {content_hash})"
        )
    parsed = json.loads(payload)
    if not isinstance(parsed, dict):
        raise ValueError(f"{db_path}: settings payload is not a JSON object")
    return parsed, payload


def resolve_default_environment_id(
    data_root: Path, env_name: str | None, env_id: str | None
) -> tuple[str | None, str]:
    """Resolve target activeRuntimeEnvironmentId from explicit ID or paired environments file."""
    if env_id:
        return env_id, "explicit"
    if not env_name:
        return None, "disabled"
    env_file = data_root / "orca-environments.json"
    if not env_file.is_file():
        return None, "not-paired"
    try:
        raw = json.loads(env_file.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise ValueError(f"{env_file}: invalid JSON: {exc}") from exc
    envs = raw.get("environments") if isinstance(raw, dict) else None
    if not isinstance(envs, list):
        return None, "not-paired"
    for entry in envs:
        if isinstance(entry, dict) and entry.get("name") == env_name:
            resolved = entry.get("id")
            if isinstance(resolved, str) and resolved:
                return resolved, "resolved"
    return None, "not-paired"


def check_active_lock(data_root: Path) -> None:
    lock_path = data_root / "orcad.lock"
    if not lock_path.is_file():
        return
    try:
        lock_data = json.loads(lock_path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return
    pid = lock_data.get("pid") if isinstance(lock_data, dict) else None
    if not isinstance(pid, int) or isinstance(pid, bool) or pid <= 0:
        return
    cmdline_path = Path(f"/proc/{pid}/cmdline")
    try:
        cmdline = cmdline_path.read_bytes().lower()
    except OSError:
        return
    if b"orca" in cmdline or b"electron" in cmdline:
        print(
            f"Refusing to modify profile-state.db while Orca is running "
            f"(active lock PID {pid} at {lock_path}). Close Orca and retry.",
            file=sys.stderr,
        )
        sys.exit(2)


def get_max_revision(con: sqlite3.Connection) -> int:
    max_rev = 0
    meta_row = con.execute(
        "SELECT value FROM profile_state_meta WHERE key = 'revision'"
    ).fetchone()
    if meta_row is not None and meta_row[0] is not None:
        max_rev = max(max_rev, int(meta_row[0]))

    existing_tables = {
        row[0]
        for row in con.execute(
            "SELECT name FROM sqlite_master WHERE type = 'table'"
        ).fetchall()
    }
    for table in REVISION_TABLES:
        if table in existing_tables:
            row = con.execute(f"SELECT COALESCE(MAX(revision), 0) FROM {table}").fetchone()
            if row is not None and row[0] is not None:
                max_rev = max(max_rev, int(row[0]))
    return max_rev


def update_db_settings(
    db_path: Path, target_mode: str | None, target_env_id: str | None
) -> tuple[bool, int | None]:
    con = sqlite3.connect(str(db_path), isolation_level=None, timeout=10.0)
    try:
        con.execute("BEGIN IMMEDIATE")
        settings, _ = load_verified_settings(con, db_path)
        if settings is None:
            con.execute("ROLLBACK")
            return False, None

        dirty = False
        if target_mode is not None and settings.get("mobilePairingConnectionMode") != target_mode:
            settings["mobilePairingConnectionMode"] = target_mode
            dirty = True
        if target_env_id is not None and settings.get("activeRuntimeEnvironmentId") != target_env_id:
            settings["activeRuntimeEnvironmentId"] = target_env_id
            dirty = True

        if not dirty:
            con.execute("ROLLBACK")
            return False, None

        new_payload = json.dumps(settings, separators=(",", ":"), ensure_ascii=False)
        new_hash = compute_sha256(new_payload)
        new_rev = get_max_revision(con) + 1
        now_ms = int(time.time() * 1000)

        con.execute(
            "UPDATE profile_state_documents "
            "SET payload = ?, revision = ?, updated_at = ?, content_hash = ? "
            "WHERE domain = 'settings'",
            (new_payload, new_rev, now_ms, new_hash),
        )
        con.execute(
            "INSERT INTO profile_state_meta (key, value) VALUES ('revision', ?) "
            "ON CONFLICT(key) DO UPDATE SET value = excluded.value",
            (str(new_rev),),
        )
        con.execute("COMMIT")
        try:
            con.execute("PRAGMA wal_checkpoint(TRUNCATE)")
        except sqlite3.OperationalError:
            pass
        return True, new_rev
    except Exception:
        try:
            if con.in_transaction:
                con.execute("ROLLBACK")
        except sqlite3.Error:
            pass
        raise
    finally:
        con.close()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--data-root", required=True, help="Orca data root directory")
    parser.add_argument(
        "--mode",
        choices=("local-only", "automatic"),
        help="Target mobilePairingConnectionMode value",
    )
    env_group = parser.add_mutually_exclusive_group()
    env_group.add_argument(
        "--default-environment-name",
        help="Paired environment name in orca-environments.json to set as activeRuntimeEnvironmentId",
    )
    env_group.add_argument(
        "--default-environment-id",
        help="Explicit environment ID to set as activeRuntimeEnvironmentId",
    )
    parser.add_argument(
        "--check",
        action="store_true",
        help="Check whether changes are needed without modifying databases",
    )
    args = parser.parse_args()

    if not args.mode and not args.default_environment_name and not args.default_environment_id:
        parser.error("at least one of --mode, --default-environment-name, or --default-environment-id is required")

    data_root = Path(os.path.expanduser(args.data_root))
    target_env_id, default_env_status = resolve_default_environment_id(
        data_root, args.default_environment_name, args.default_environment_id
    )

    profiles_dir = data_root / "profiles"
    if not profiles_dir.is_dir():
        out = {"changed": False, "needs_change": False, "profiles": []}
        if args.default_environment_name or args.default_environment_id:
            out["default_environment_status"] = default_env_status
        print(json.dumps(out))
        return 0

    db_paths = sorted(profiles_dir.glob("*/profile-state.db"))
    if not db_paths:
        out = {"changed": False, "needs_change": False, "profiles": []}
        if args.default_environment_name or args.default_environment_id:
            out["default_environment_status"] = default_env_status
        print(json.dumps(out))
        return 0

    profiles_report: list[dict] = []
    to_update: list[Path] = []

    for db_path in db_paths:
        profile_name = db_path.parent.name
        con = sqlite3.connect(f"file:{db_path}?mode=ro", uri=True)
        try:
            settings, _ = load_verified_settings(con, db_path)
        finally:
            con.close()

        if settings is None:
            profiles_report.append({"profile": profile_name, "status": "no-settings-row"})
            continue

        current_mode = settings.get("mobilePairingConnectionMode")
        current_env_id = settings.get("activeRuntimeEnvironmentId")
        mode_needs = bool(args.mode and current_mode != args.mode)
        env_needs = bool(target_env_id and current_env_id != target_env_id)

        if not mode_needs and not env_needs:
            entry = {
                "profile": profile_name,
                "status": "ok",
                "mode": current_mode,
                "activeRuntimeEnvironmentId": current_env_id,
            }
            if args.default_environment_name or args.default_environment_id:
                entry["default_environment_status"] = default_env_status
            profiles_report.append(entry)
        else:
            entry = {
                "profile": profile_name,
                "status": "needs-change" if args.check else "pending",
                "mode": current_mode,
                "activeRuntimeEnvironmentId": current_env_id,
            }
            if mode_needs:
                entry["current_mode"] = current_mode
                entry["target_mode"] = args.mode
            if env_needs:
                entry["current_activeRuntimeEnvironmentId"] = current_env_id
                entry["target_activeRuntimeEnvironmentId"] = target_env_id
            if args.default_environment_name or args.default_environment_id:
                entry["default_environment_status"] = default_env_status
            profiles_report.append(entry)
            to_update.append(db_path)

    if args.check or not to_update:
        out = {
            "changed": False,
            "needs_change": bool(to_update),
            "profiles": profiles_report,
        }
        if args.default_environment_name or args.default_environment_id:
            out["default_environment_status"] = default_env_status
        print(json.dumps(out))
        return 0

    check_active_lock(data_root)

    actually_changed = False
    for entry in profiles_report:
        if entry.get("status") != "pending":
            continue
        db_path = profiles_dir / entry["profile"] / "profile-state.db"
        did_change, new_rev = update_db_settings(db_path, args.mode, target_env_id)
        if did_change:
            actually_changed = True
            entry["status"] = "updated"
            entry["revision"] = new_rev
            if args.mode:
                entry["mode"] = args.mode
            if target_env_id:
                entry["activeRuntimeEnvironmentId"] = target_env_id
        else:
            entry["status"] = "ok"

    out = {
        "changed": actually_changed,
        "needs_change": False,
        "profiles": profiles_report,
    }
    if args.default_environment_name or args.default_environment_id:
        out["default_environment_status"] = default_env_status
    print(json.dumps(out))
    return 0


if __name__ == "__main__":
    sys.exit(main())
