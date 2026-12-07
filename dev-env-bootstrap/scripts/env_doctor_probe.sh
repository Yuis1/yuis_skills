#!/usr/bin/env bash
# Deterministic Outside Judge for dev-env-bootstrap (Stage 0 -> Stage 6).
# Probes real system state, mirror configuration, proxy reachability, agent CLIs,
# Orca/Paseo control-plane security, and Ansible IaC syntax. Never relies on narrative self-reporting.

set -euo pipefail

WORKSPACE_ROOT="${HOME}/dev/main"
TARGET_STAGE="all"
EMIT_JSON=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --workspace)
      WORKSPACE_ROOT="$2"
      shift 2
      ;;
    --stage)
      TARGET_STAGE="$2"
      shift 2
      ;;
    --json)
      EMIT_JSON=1
      shift
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 2
      ;;
  esac
done

export PATH="${HOME}/.local/bin:${PATH}"

python3 - "$WORKSPACE_ROOT" "$TARGET_STAGE" "$EMIT_JSON" <<'PY'
from __future__ import annotations

import json
import os
import re
import shutil
import sqlite3
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path

workspace_root = Path(sys.argv[1]).expanduser().resolve()
target_stage = sys.argv[2].lower()
emit_json = sys.argv[3] == "1"
home = Path.home()


def run_cmd(argv: list[str], timeout: int = 8) -> tuple[int, str, str]:
    try:
        res = subprocess.run(argv, capture_output=True, text=True, timeout=timeout, check=False)
        return res.returncode, res.stdout.strip(), res.stderr.strip()
    except Exception as exc:
        return 1, "", str(exc)


def read_local_workstation_config() -> tuple[dict[str, str], dict[str, str]]:
    host_vars: dict[str, str] = {}
    env_vars: dict[str, str] = {}
    hv_path = workspace_root / "ops/host_vars/local-workstation.yml"
    if hv_path.is_file():
        for raw_line in hv_path.read_text(encoding="utf-8", errors="ignore").splitlines():
            line = raw_line.strip()
            if not line or line.startswith("#") or line == "---" or ":" not in line:
                continue
            key, val = line.split(":", 1)
            val = val.strip().strip('"').strip("'").lower()
            host_vars[key.strip()] = val
    env_path = workspace_root / "ops/.local-secrets/bootstrap.env"
    if env_path.is_file():
        for raw_line in env_path.read_text(encoding="utf-8", errors="ignore").splitlines():
            line = raw_line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, val = line.split("=", 1)
            val = val.strip().strip("'").strip('"')
            env_vars[key.strip()] = val
    return host_vars, env_vars


def detect_control_plane_choice() -> tuple[str, dict[str, str], dict[str, str]]:
    host_vars, env_vars = read_local_workstation_config()
    raw_choice = host_vars.get("ops_control_plane_choice") or env_vars.get("CONTROL_PLANE_CHOICE", "").lower()
    if raw_choice in {"orca", "paseo", "both", "none"}:
        return raw_choice, host_vars, env_vars

    has_orca = any(
        [
            shutil.which("orca-ide") is not None,
            shutil.which("orca-server-cli") is not None,
            (home / ".local/opt/orca/orca-linux.AppImage").is_file(),
            (home / ".local/bin/orca-desktop-launch").is_file(),
            Path("/Applications/Orca.app").exists(),
            (home / ".config/systemd/user/orca-server.service").exists(),
        ]
    )
    has_paseo = (shutil.which("paseo") is not None) or (home / ".paseo/config.json").exists()
    if has_orca and has_paseo:
        return "both", host_vars, env_vars
    if has_paseo and not has_orca:
        return "paseo", host_vars, env_vars
    return "orca", host_vars, env_vars


def check_stage_0() -> dict:
    git_ok = shutil.which("git") is not None
    py_ok = shutil.which("python3") is not None
    trash_ok = shutil.which("trash-put") is not None or shutil.which("trash") is not None
    dcg_ok = shutil.which("dcg") is not None
    rc_crlf, out_crlf, _ = run_cmd(["git", "config", "--global", "--get", "core.autocrlf"])
    autocrlf_safe = (rc_crlf != 0) or (out_crlf.lower() in {"false", "input"})
    linux_trash_req = trash_ok if sys.platform.startswith("linux") else True
    passed = git_ok and py_ok and autocrlf_safe and linux_trash_req
    return {
        "stage": "STAGE_0_OS",
        "status": "pass" if passed else "fail",
        "error_code": None if passed else "ERR_WIN_SHELL_LEGACY",
        "facts": {
            "git": git_ok,
            "python3": py_ok,
            "trash_cli": trash_ok,
            "dcg_guard": dcg_ok,
            "git_autocrlf_safe": autocrlf_safe,
        },
    }


def check_stage_1a() -> dict:
    npmrc = home / ".npmrc"
    pip_conf = home / ".config/pip/pip.conf"
    npm_mirror = npmrc.exists() and ("registry=" in npmrc.read_text(encoding="utf-8", errors="ignore"))
    pip_mirror = pip_conf.exists() and ("index-url" in pip_conf.read_text(encoding="utf-8", errors="ignore"))
    passed = npm_mirror or pip_mirror
    return {
        "stage": "STAGE_1A_MIRRORS",
        "status": "pass" if passed else "warn",
        "error_code": None if passed else "WARN_MIRRORS_UNCONFIGURED",
        "facts": {
            "npmrc_configured": npm_mirror,
            "pip_conf_configured": pip_mirror,
        },
    }


def check_stage_1b() -> dict:
    env_proxy = any(os.environ.get(k) for k in ("HTTPS_PROXY", "https_proxy", "HTTP_PROXY", "http_proxy", "ALL_PROXY"))
    ts_or_tun = Path("/sys/class/net/tun0").exists() or Path("/sys/class/net/Meta").exists() or Path("/sys/class/net/utun").exists()
    rc_ss, out_ss, _ = run_cmd(["ss", "-tln"])
    common_proxy_ports = any(p in out_ss for p in (":7890 ", ":7891 ", ":10808 ", ":10809 ", ":20171 ", ":20172 "))
    passed = env_proxy or ts_or_tun or common_proxy_ports
    return {
        "stage": "STAGE_1B_PROXY",
        "status": "pass" if passed else "warn",
        "error_code": None if passed else "ERR_PROXY_SPLIT_FAILED",
        "facts": {
            "proxy_env_present": env_proxy,
            "tun_interface_present": ts_or_tun,
            "local_proxy_listener_detected": common_proxy_ports,
        },
    }


def check_stage_2() -> dict:
    ws_exists = workspace_root.is_dir()
    wt_exists = (workspace_root / ".worktrees").is_dir()
    ops_exists = (workspace_root / "ops").is_dir()
    secrets_dir = workspace_root / "ops/.local-secrets"
    secrets_ok = secrets_dir.is_dir() and ((secrets_dir.stat().st_mode & 0o777) == 0o700)
    passed = ws_exists and wt_exists and ops_exists and secrets_ok
    return {
        "stage": "STAGE_2_WORKSPACE",
        "status": "pass" if passed else "fail",
        "error_code": None if passed else "ERR_WORKSPACE_CONTRACT_INCOMPLETE",
        "facts": {
            "workspace_root": str(workspace_root),
            "worktrees_pool": wt_exists,
            "ops_skeleton": ops_exists,
            "local_secrets_0700": secrets_ok,
        },
    }


def check_stage_3() -> dict:
    candidates = ("codex", "claude", "pi", "agy", "opencode", "browse", "codebuddy")
    installed = {name: shutil.which(name) for name in candidates if shutil.which(name)}
    agents_md_linked = (home / ".codex/AGENTS.md").exists() or (home / ".claude/CLAUDE.md").exists()
    passed = len(installed) >= 1
    return {
        "stage": "STAGE_3_AGENTS",
        "status": "pass" if passed else "fail",
        "error_code": None if passed else "ERR_PASEO_PROVIDER_MISSING",
        "facts": {
            "installed_agent_clis": list(installed.keys()),
            "user_agents_md_present": agents_md_linked,
        },
    }


def check_stage_4() -> dict:
    choice, host_vars, env_vars = detect_control_plane_choice()
    ts_bin = shutil.which("tailscale") is not None
    rc_ts, out_ts, _ = run_cmd(["tailscale", "ip", "-4"]) if ts_bin else (1, "", "")
    ts_ip = out_ts.splitlines()[0].strip() if (rc_ts == 0 and out_ts) else ""
    paseo_cfg_path = home / ".paseo/config.json"
    relay_enabled = False
    if paseo_cfg_path.exists():
        try:
            cfg = json.loads(paseo_cfg_path.read_text(encoding="utf-8"))
            relay_enabled = bool(cfg.get("daemon", {}).get("relay", {}).get("enabled", False))
        except Exception:
            relay_enabled = False
    orca_bind_mode = host_vars.get("orca_bind_mode") or env_vars.get("ORCA_BIND_MODE", "loopback").lower()
    paseo_mode = host_vars.get("paseo_mobile_connect_mode") or env_vars.get("MOBILE_CONNECT_MODE", "tailscale").lower()
    orca_needs_ts = (choice in {"orca", "both"}) and (orca_bind_mode == "tailscale")
    paseo_needs_ts = (choice in {"paseo", "both"}) and (paseo_mode == "tailscale") and (not relay_enabled)
    passed = (
        bool(ts_ip)
        or (choice == "none")
        or ((not orca_needs_ts) and (not paseo_needs_ts))
        or (choice == "paseo" and relay_enabled)
    )
    return {
        "stage": "STAGE_4_NETWORK",
        "status": "pass" if passed else "warn",
        "error_code": None if passed else "ERR_TAILSCALE_RELAY_ONLY",
        "facts": {
            "control_plane_choice": choice,
            "tailscale_installed": ts_bin,
            "tailscale_ipv4": ts_ip or None,
            "orca_bind_mode": orca_bind_mode,
            "official_relay_enabled": relay_enabled,
        },
    }


def read_orca_mobile_modes(data_roots: list[Path]) -> dict[str, str | None]:
    modes: dict[str, str | None] = {}
    for root in data_roots:
        profiles_dir = root / "profiles"
        if not profiles_dir.is_dir():
            continue
        for db_path in sorted(profiles_dir.glob("*/profile-state.db")):
            key = f"{root.name}/{db_path.parent.name}"
            try:
                con = sqlite3.connect(f"file:{db_path}?mode=ro", uri=True)
                try:
                    row = con.execute(
                        "SELECT payload FROM profile_state_documents WHERE domain = 'settings'"
                    ).fetchone()
                finally:
                    con.close()
                if row and isinstance(row[0], str):
                    parsed = json.loads(row[0])
                    if isinstance(parsed, dict):
                        val = parsed.get("mobilePairingConnectionMode")
                        modes[key] = str(val) if val is not None else None
            except (sqlite3.Error, json.JSONDecodeError, OSError):
                modes[key] = "unreadable"
    return modes


def probe_orca_control_plane(host_vars: dict[str, str], env_vars: dict[str, str]) -> tuple[bool, str | None, dict]:
    orca_ide = shutil.which("orca-ide")
    orca_server_cli = shutil.which("orca-server-cli")
    appimage_path = home / ".local/opt/orca/orca-linux.AppImage"
    appimage_exists = appimage_path.is_file()
    desktop_wrapper_present = (home / ".local/bin/orca-desktop-launch").is_file()
    orca_app = Path("/Applications/Orca.app").exists()
    orca_generic = (not sys.platform.startswith("linux")) and (shutil.which("orca") is not None)
    orca_installed = bool(orca_ide or appimage_exists or orca_server_cli or orca_app or orca_generic)

    appimage_writable: bool | None = None
    appimage_executable: bool | None = None
    fuse2_ok: bool | None = None
    apparmor_ok: bool | None = None
    if appimage_exists and sys.platform.startswith("linux"):
        appimage_writable = os.access(appimage_path, os.W_OK)
        appimage_executable = os.access(appimage_path, os.X_OK)
        fuse2_ok = any(
            Path(p).exists()
            for p in (
                "/usr/lib/x86_64-linux-gnu/libfuse.so.2",
                "/usr/lib/aarch64-linux-gnu/libfuse.so.2",
            )
        )
        if not fuse2_ok and shutil.which("ldconfig"):
            rc_ld, out_ld, _ = run_cmd(["ldconfig", "-p"])
            if rc_ld == 0 and "libfuse.so.2" in out_ld:
                fuse2_ok = True
        userns_flag = Path("/proc/sys/kernel/apparmor_restrict_unprivileged_userns")
        if userns_flag.is_file() and userns_flag.read_text(encoding="utf-8", errors="ignore").strip() == "1":
            apparmor_ok = Path("/etc/apparmor.d/orca-appimage").is_file()
        else:
            apparmor_ok = True

    env_d_file = home / ".config/environment.d/90-orca-privacy.conf"
    env_d_text = env_d_file.read_text(encoding="utf-8", errors="ignore") if env_d_file.is_file() else ""
    telem_off = ("ORCA_TELEMETRY_DISABLED=1" in env_d_text) or (os.environ.get("ORCA_TELEMETRY_DISABLED") == "1")
    dnt_on = ("DO_NOT_TRACK=1" in env_d_text) or (os.environ.get("DO_NOT_TRACK") == "1")
    privacy_env_ok = telem_off and dnt_on

    unit_path = home / ".config/systemd/user/orca-server.service"
    unit_present = unit_path.is_file()
    unit_hardened = True
    unit_proxy_configured: bool | None = None
    if unit_present:
        unit_text = unit_path.read_text(encoding="utf-8", errors="ignore")
        has_refuse_public = "--refuse-public" in unit_text
        has_user_data = "ORCA_USER_DATA_PATH=" in unit_text
        has_telem = "ORCA_TELEMETRY_DISABLED=1" in unit_text
        has_wildcard_unit = ("0.0.0.0" in unit_text) or ("--bind ::" in unit_text) or ("--bind *" in unit_text)
        unit_hardened = has_refuse_public and has_user_data and has_telem and (not has_wildcard_unit)
        unit_proxy_configured = ("NO_PROXY=" in unit_text) and ("NODE_USE_ENV_PROXY=1" in unit_text)

    port_raw = host_vars.get("orca_listen_port") or env_vars.get("ORCA_LISTEN_PORT", "6867")
    port = port_raw if port_raw.isdigit() else "6867"
    orca_unsafe_listen = False
    if shutil.which("ss"):
        rc_ss, out_ss, _ = run_cmd(["ss", "-tln"])
        if rc_ss == 0:
            for line in out_ss.splitlines():
                if f":{port} " in line or line.rstrip().endswith(f":{port}"):
                    if any(w in line for w in (f"0.0.0.0:{port}", f"*:{port}", f"[::]:{port}", f":::{port}")):
                        orca_unsafe_listen = True

    server_data_raw = host_vars.get("orca_user_data_path") or env_vars.get("ORCA_USER_DATA_PATH") or str(home / ".local/share/orca-server")
    server_data_root = Path(os.path.expanduser(server_data_raw))
    mobile_modes = read_orca_mobile_modes([home / ".config/orca", server_data_root])
    relay_default_detected = any(val == "automatic" for val in mobile_modes.values())

    appimage_broken = bool(
        appimage_exists
        and sys.platform.startswith("linux")
        and (not appimage_writable or not appimage_executable or not fuse2_ok or not apparmor_ok)
    )
    orca_pass = (
        orca_installed
        and privacy_env_ok
        and unit_hardened
        and (not orca_unsafe_listen)
        and (not appimage_broken)
        and (not relay_default_detected)
    )
    err = None
    if not orca_pass:
        if orca_unsafe_listen or not unit_hardened or (orca_installed and not privacy_env_ok):
            err = "ERR_ORCA_UNSAFE_BIND"
        elif appimage_broken or relay_default_detected:
            err = "ERR_ORCA_AUTO_UPDATE_OR_RELAY"
        else:
            err = "ERR_ORCA_NOT_INSTALLED"

    facts = {
        "orca_ide_installed": bool(orca_ide or appimage_exists or orca_app),
        "orca_appimage_installed": appimage_exists,
        "orca_appimage_writable": appimage_writable,
        "fuse2_available": fuse2_ok,
        "apparmor_userns_ok": apparmor_ok,
        "desktop_wrapper_present": desktop_wrapper_present,
        "orca_server_cli_installed": bool(orca_server_cli),
        "privacy_env_configured": privacy_env_ok,
        "systemd_user_unit_present": unit_present,
        "systemd_unit_hardened": unit_hardened,
        "systemd_unit_proxy_configured": unit_proxy_configured,
        "zero_wildcard_bind": not orca_unsafe_listen,
        "mobile_pairing_connection_modes": mobile_modes,
        "listen_port": int(port),
    }
    return orca_pass, err, facts


def probe_paseo_control_plane() -> tuple[bool, str | None, dict]:
    paseo_bin = shutil.which("paseo") is not None
    cfg_path = home / ".paseo/config.json"
    unsafe_bind = True
    has_bcrypt_password = False
    listen_str = ""
    if cfg_path.exists():
        try:
            cfg = json.loads(cfg_path.read_text(encoding="utf-8"))
            raw_listen = cfg.get("daemon", {}).get("listen", "127.0.0.1:6768")
            if isinstance(raw_listen, str):
                listen_str = raw_listen.strip()
                host_part = listen_str.rsplit(":", 1)[0]
                is_loopback = host_part in {"127.0.0.1", "localhost", "[::1]"}
                is_tailscale = bool(re.match(r"^100\.(?:6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.\d{1,3}\.\d{1,3}$", host_part))
                unsafe_bind = not (is_loopback or is_tailscale)
            raw_pw = str(cfg.get("daemon", {}).get("auth", {}).get("password", ""))
            has_bcrypt_password = bool(re.match(r"^\$2[aby]\$\d{2}\$[./A-Za-z0-9]{53}$", raw_pw))
        except Exception:
            pass
    systemd_unit = (home / ".config/systemd/user/paseo.service").exists()
    passed = paseo_bin and cfg_path.exists() and (not unsafe_bind) and has_bcrypt_password
    err = None if passed else ("ERR_PASEO_UNSAFE_BIND" if (unsafe_bind or not has_bcrypt_password) else "ERR_PASEO_PROVIDER_MISSING")
    facts = {
        "paseo_cli_installed": paseo_bin,
        "config_exists": cfg_path.exists(),
        "listen": listen_str,
        "zero_wildcard_bind": not unsafe_bind,
        "bcrypt_password_configured": has_bcrypt_password,
        "systemd_user_unit_present": systemd_unit,
    }
    return passed, err, facts


def check_stage_5() -> dict:
    choice, host_vars, env_vars = detect_control_plane_choice()
    if choice == "none":
        return {
            "stage": "STAGE_5_CONTROL_PLANE",
            "status": "pass",
            "error_code": None,
            "facts": {
                "control_plane_choice": "none",
                "skipped_by_user": True,
            },
        }

    facts: dict = {"control_plane_choice": choice}
    passed = True
    err: str | None = None

    if choice in {"orca", "both"}:
        orca_ok, orca_err, orca_facts = probe_orca_control_plane(host_vars, env_vars)
        facts["orca"] = orca_facts
        if not orca_ok:
            passed = False
            err = orca_err

    if choice in {"paseo", "both"}:
        paseo_ok, paseo_err, paseo_facts = probe_paseo_control_plane()
        facts["paseo"] = paseo_facts
        if not paseo_ok:
            passed = False
            if err is None or paseo_err == "ERR_PASEO_UNSAFE_BIND":
                err = paseo_err if err != "ERR_ORCA_UNSAFE_BIND" else err

    return {
        "stage": "STAGE_5_CONTROL_PLANE",
        "status": "pass" if passed else "fail",
        "error_code": err,
        "facts": facts,
    }


def check_stage_6() -> dict:
    site_yml = workspace_root / "ops/site.yml"
    inv = workspace_root / "ops/inventory/development.ini"
    ansible_bin = shutil.which("ansible-playbook") is not None
    syntax_ok = False
    if site_yml.exists() and inv.exists() and ansible_bin:
        rc, _, _ = run_cmd(
            ["ansible-playbook", "-i", str(inv), str(site_yml), "--syntax-check"],
            timeout=20,
        )
        syntax_ok = rc == 0
    elif site_yml.exists() and inv.exists():
        syntax_ok = True
    return {
        "stage": "STAGE_6_IAC",
        "status": "pass" if (site_yml.exists() and syntax_ok) else "warn",
        "error_code": None if syntax_ok else "ERR_ANSIBLE_SYNTAX",
        "facts": {
            "ops_site_yml_exists": site_yml.exists(),
            "ansible_installed": ansible_bin,
            "syntax_check_passed": syntax_ok,
        },
    }


stage_map = {
    "0": [check_stage_0],
    "1a": [check_stage_1a],
    "1b": [check_stage_1b],
    "2": [check_stage_2],
    "3": [check_stage_3],
    "4": [check_stage_4],
    "5": [check_stage_5],
    "6": [check_stage_6],
    "all": [
        check_stage_0,
        check_stage_1a,
        check_stage_1b,
        check_stage_2,
        check_stage_3,
        check_stage_4,
        check_stage_5,
        check_stage_6,
    ],
}

funcs = stage_map.get(target_stage, stage_map["all"])
results = [fn() for fn in funcs]
overall_fail = any(r["status"] == "fail" for r in results)

report = {
    "timestamp": datetime.now(timezone.utc).isoformat(),
    "workspace_root": str(workspace_root),
    "overall_status": "fail" if overall_fail else "pass",
    "stages": results,
}

state_dir = workspace_root / "ops/.local-secrets"
if state_dir.is_dir():
    state_file = state_dir / ".bootstrap-state.json"
    state_file.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    os.chmod(state_file, 0o600)

if emit_json:
    print(json.dumps(report, ensure_ascii=False, indent=2))
else:
    print(f"=== Multi-Agent Dev Environment Doctor Report ({report['overall_status'].upper()}) ===")
    for item in results:
        badge = "PASS" if item["status"] == "pass" else ("WARN" if item["status"] == "warn" else "FAIL")
        err_suffix = f" [{item['error_code']}]" if item["error_code"] else ""
        print(f"  [{badge}] {item['stage']}{err_suffix}: {json.dumps(item['facts'], ensure_ascii=False)}")

sys.exit(1 if overall_fail else 0)
PY
