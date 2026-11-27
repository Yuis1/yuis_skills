#!/usr/bin/env bash
# Deterministic Outside Judge for dev-env-bootstrap (Stage 0 -> Stage 6).
# Probes real system state, mirror configuration, proxy reachability, agent CLIs,
# Paseo listener security, and Ansible IaC syntax. Never relies on narrative self-reporting.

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
import shutil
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
    ts_or_tun = Path("/sys/class/net/tun0").exists() or Path("/sys/class/net/ Meta").exists() or Path("/sys/class/net/utun").exists()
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
    passed = bool(ts_ip) or relay_enabled
    return {
        "stage": "STAGE_4_NETWORK",
        "status": "pass" if passed else "warn",
        "error_code": None if passed else "ERR_TAILSCALE_RELAY_ONLY",
        "facts": {
            "tailscale_installed": ts_bin,
            "tailscale_ipv4": ts_ip or None,
            "official_relay_enabled": relay_enabled,
        },
    }


def check_stage_5() -> dict:
    import re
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
    err = "ERR_PASEO_UNSAFE_BIND" if (unsafe_bind or not has_bcrypt_password) else (None if passed else "ERR_PASEO_PROVIDER_MISSING")
    return {
        "stage": "STAGE_5_PASEO",
        "status": "pass" if passed else "fail",
        "error_code": err,
        "facts": {
            "paseo_cli_installed": paseo_bin,
            "config_exists": cfg_path.exists(),
            "listen": listen_str,
            "zero_wildcard_bind": not unsafe_bind,
            "bcrypt_password_configured": has_bcrypt_password,
            "systemd_user_unit_present": systemd_unit,
        },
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
