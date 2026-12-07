#!/usr/bin/env python3
"""Atomically converge Orca profile mobilePairingConnectionMode in SQLite."""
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


def update_db_mode(db_path: Path, target_mode: str) -> tuple[bool, int | None]:
    con = sqlite3.connect(str(db_path), isolation_level=None, timeout=10.0)
    try:
        con.execute("BEGIN IMMEDIATE")
        settings, _ = load_verified_settings(con, db_path)
        if settings is None:
            con.execute("ROLLBACK")
            return False, None
        if settings.get("mobilePairingConnectionMode") == target_mode:
            con.execute("ROLLBACK")
            return False, None

        settings["mobilePairingConnectionMode"] = target_mode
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
        required=True,
        choices=("local-only", "automatic"),
        help="Target mobilePairingConnectionMode value",
    )
    parser.add_argument(
        "--check",
        action="store_true",
        help="Check whether changes are needed without modifying databases",
    )
    args = parser.parse_args()

    data_root = Path(os.path.expanduser(args.data_root))
    profiles_dir = data_root / "profiles"
    if not profiles_dir.is_dir():
        print(json.dumps({"changed": False, "needs_change": False, "profiles": []}))
        return 0

    db_paths = sorted(profiles_dir.glob("*/profile-state.db"))
    if not db_paths:
        print(json.dumps({"changed": False, "needs_change": False, "profiles": []}))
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
        if current_mode == args.mode:
            profiles_report.append(
                {"profile": profile_name, "status": "ok", "mode": current_mode}
            )
        else:
            profiles_report.append(
                {
                    "profile": profile_name,
                    "status": "needs-change" if args.check else "pending",
                    "current_mode": current_mode,
                    "target_mode": args.mode,
                }
            )
            to_update.append(db_path)

    if args.check or not to_update:
        print(
            json.dumps(
                {
                    "changed": False,
                    "needs_change": bool(to_update),
                    "profiles": profiles_report,
                }
            )
        )
        return 0

    check_active_lock(data_root)

    actually_changed = False
    for entry in profiles_report:
        if entry.get("status") != "pending":
            continue
        db_path = profiles_dir / entry["profile"] / "profile-state.db"
        did_change, new_rev = update_db_mode(db_path, args.mode)
        if did_change:
            actually_changed = True
            entry["status"] = "updated"
            entry["revision"] = new_rev
        else:
            entry["status"] = "ok"

    print(
        json.dumps(
            {
                "changed": actually_changed,
                "needs_change": False,
                "profiles": profiles_report,
            }
        )
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
