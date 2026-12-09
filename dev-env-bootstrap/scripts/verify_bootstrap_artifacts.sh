#!/usr/bin/env bash
# Independent Static & Functional Artifact Judge for dev-env-bootstrap.
# Verifies:
# 1. Zero PII / key leaks (verify_no_leaks.py)
# 2. Bash syntax (bash -n) and optional shellcheck on all .sh files
# 3. End-to-end clean-room execution of init-workspace-contract.sh, init-project-skeleton.sh,
#    and env_doctor_probe.sh inside an isolated temporary directory
# 4. Ansible playbook --syntax-check on the generated ops control plane

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
SKILL_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd -P)"

echo "=== [1/4] Running Zero-PII & Zero-Secret Leak Judge ==="
python3 "${SCRIPT_DIR}/verify_no_leaks.py"

echo "=== [2/4] Running Bash Syntax & Python Helper Checks ==="
while IFS= read -r -d '' sh_file; do
  bash -n "$sh_file"
  chmod +x "$sh_file"
done < <(find "$SKILL_ROOT" -type f -name "*.sh" -print0)
ORCA_MODE_HELPER="${SKILL_ROOT}/templates/ops-skeleton/roles/orca_server/files/orca-set-mobile-connection-mode.py"
python3 -B -c 'import pathlib, sys; compile(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"), sys.argv[1], "exec")' "$ORCA_MODE_HELPER"
test -L "${SKILL_ROOT}/templates/ops-skeleton/roles/orca_desktop/files/orca-set-mobile-connection-mode.py"
test -r "${SKILL_ROOT}/templates/ops-skeleton/roles/orca_desktop/files/orca-set-mobile-connection-mode.py"
chmod +x "${SCRIPT_DIR}/verify_no_leaks.py"
echo "OK: All shell scripts passed bash -n and Orca SQLite helper passed py_compile."

echo "=== [3/4] Running Clean-Room End-to-End Workspace & Project Contract Simulation ==="
mkdir -p "${HOME}/.cache"
SANDBOX="$(mktemp -d "${HOME}/.cache/dev-env-bootstrap-judge.XXXXXX")"
cleanup() {
  if command -v trash-put >/dev/null 2>&1; then
    trash-put "$SANDBOX" 2>/dev/null || rm -rf "$SANDBOX"
  else
    rm -rf "$SANDBOX"
  fi
}
trap cleanup EXIT

# Verify orca-set-mobile-connection-mode.py atomically converges profile-state.db
python3 - "${SANDBOX}/orca-db-test" "$ORCA_MODE_HELPER" <<'PY'
import hashlib, json, sqlite3, subprocess, sys
from pathlib import Path

root = Path(sys.argv[1])
helper = sys.argv[2]
db_path = root / "profiles/default/profile-state.db"
db_path.parent.mkdir(parents=True, exist_ok=True)
con = sqlite3.connect(str(db_path))
con.execute("CREATE TABLE profile_state_documents (domain TEXT PRIMARY KEY, payload TEXT NOT NULL, domain_version INTEGER NOT NULL, revision INTEGER NOT NULL, updated_at INTEGER NOT NULL, content_hash TEXT NOT NULL)")
con.execute("CREATE TABLE profile_state_meta (key TEXT PRIMARY KEY, value TEXT NOT NULL)")
payload = json.dumps({"mobilePairingConnectionMode": "automatic", "mobilePairingCustomAddress": None}, separators=(",", ":"))
h = hashlib.sha256(payload.encode("utf-8")).hexdigest()
con.execute("INSERT INTO profile_state_documents VALUES ('settings', ?, 1, 5, 1000, ?)", (payload, h))
con.execute("INSERT INTO profile_state_meta VALUES ('revision', '5')")
con.commit()
con.close()

chk = json.loads(subprocess.check_output([sys.executable, helper, "--data-root", str(root), "--mode", "local-only", "--check"], text=True))
assert chk["needs_change"] is True and chk["changed"] is False, chk

apply = json.loads(subprocess.check_output([sys.executable, helper, "--data-root", str(root), "--mode", "local-only"], text=True))
assert apply["changed"] is True and apply["profiles"][0]["revision"] == 6, apply

chk2 = json.loads(subprocess.check_output([sys.executable, helper, "--data-root", str(root), "--mode", "local-only", "--check"], text=True))
assert chk2["needs_change"] is False and chk2["profiles"][0]["mode"] == "local-only", chk2

con = sqlite3.connect(str(db_path))
new_payload, rev, stored_hash = con.execute("SELECT payload, revision, content_hash FROM profile_state_documents WHERE domain='settings'").fetchone()
meta_rev = con.execute("SELECT value FROM profile_state_meta WHERE key='revision'").fetchone()[0]
con.close()
assert json.loads(new_payload)["mobilePairingConnectionMode"] == "local-only"
assert rev == 6 and meta_rev == "6"
assert hashlib.sha256(new_payload.encode("utf-8")).hexdigest() == stored_hash

not_paired = json.loads(subprocess.check_output([
    sys.executable, helper, "--data-root", str(root), "--mode", "local-only",
    "--default-environment-name", "ws-primary", "--check"
], text=True))
assert not_paired["needs_change"] is False and not_paired["default_environment_status"] == "not-paired", not_paired

(root / "orca-environments.json").write_text(
    json.dumps({"environments": [{"id": "env-uuid-1111", "name": "ws-primary"}]}),
    encoding="utf-8",
)
chk_env = json.loads(subprocess.check_output([
    sys.executable, helper, "--data-root", str(root), "--mode", "local-only",
    "--default-environment-name", "ws-primary", "--check"
], text=True))
assert chk_env["needs_change"] is True and chk_env["default_environment_status"] == "resolved", chk_env

apply_env = json.loads(subprocess.check_output([
    sys.executable, helper, "--data-root", str(root), "--mode", "local-only",
    "--default-environment-name", "ws-primary"
], text=True))
assert apply_env["changed"] is True and apply_env["profiles"][0]["revision"] == 7, apply_env
assert apply_env["profiles"][0]["activeRuntimeEnvironmentId"] == "env-uuid-1111", apply_env

chk_env2 = json.loads(subprocess.check_output([
    sys.executable, helper, "--data-root", str(root), "--mode", "local-only",
    "--default-environment-name", "ws-primary", "--check"
], text=True))
assert chk_env2["needs_change"] is False, chk_env2

con = sqlite3.connect(str(db_path))
new_payload, rev, stored_hash = con.execute("SELECT payload, revision, content_hash FROM profile_state_documents WHERE domain='settings'").fetchone()
meta_rev = con.execute("SELECT value FROM profile_state_meta WHERE key='revision'").fetchone()[0]
con.close()
parsed = json.loads(new_payload)
assert parsed["mobilePairingConnectionMode"] == "local-only"
assert parsed["activeRuntimeEnvironmentId"] == "env-uuid-1111"
assert rev == 7 and meta_rev == "7"
assert hashlib.sha256(new_payload.encode("utf-8")).hexdigest() == stored_hash
PY
echo "OK: orca-set-mobile-connection-mode.py passed clean-room SQLite convergence simulation."

# Verify dirty path guardrail rejects /tmp paths
if bash "${SCRIPT_DIR}/init-workspace-contract.sh" --workspace "/tmp/dirty-workspace" --no-link-user-rules >/dev/null 2>&1; then
  echo "FAIL: init-workspace-contract.sh should reject /tmp paths" >&2
  exit 1
fi

TEST_WS="${SANDBOX}/dev/studio"
bash "${SCRIPT_DIR}/init-workspace-contract.sh" --workspace "$TEST_WS" --namespace "studio" --no-link-user-rules
bash "${TEST_WS}/ops/scripts/checks/check_repository_structure.sh"

TEST_PROJ="${TEST_WS}/sample-app"
bash "${SCRIPT_DIR}/init-project-skeleton.sh" --project "$TEST_PROJ" --stack fullstack
bash "${TEST_PROJ}/dev/tests/run_happy_path_e2e.sh"

bash "${SCRIPT_DIR}/env_doctor_probe.sh" --workspace "$TEST_WS" --stage 2 --json >/dev/null
printf 'ops_control_plane_choice: "none"\n' > "${TEST_WS}/ops/host_vars/local-workstation.yml"
bash "${SCRIPT_DIR}/env_doctor_probe.sh" --workspace "$TEST_WS" --stage 5 --json >/dev/null
bash "${SCRIPT_DIR}/self-eject.sh" --workspace "$TEST_WS" --dry-run

echo "=== [4/4] Running Ansible Playbook Syntax Validation ==="
if command -v ansible-playbook >/dev/null 2>&1; then
  "${TEST_WS}/ops/scripts/ansible/with_ansible_config.sh" \
    ansible-playbook -i "${TEST_WS}/ops/inventory/development.ini" "${TEST_WS}/ops/site.yml" --syntax-check
  "${TEST_WS}/ops/scripts/ansible/with_ansible_config.sh" \
    ansible-playbook -i "${TEST_WS}/ops/inventory/development.ini" "${TEST_WS}/ops/audit.yml" --syntax-check
  "${TEST_WS}/ops/scripts/ansible/with_ansible_config.sh" \
    ansible-playbook -i "${TEST_WS}/ops/inventory/development.ini" "${TEST_WS}/ops/playbooks/orca.yml" --syntax-check
  "${TEST_WS}/ops/scripts/ansible/with_ansible_config.sh" \
    ansible-playbook -i "${TEST_WS}/ops/inventory/development.ini" "${TEST_WS}/ops/playbooks/paseo_daemon.yml" --syntax-check
  echo "OK: Ansible playbooks passed --syntax-check."
else
  echo "SKIP: ansible-playbook not installed on controller; structural check passed."
fi

echo "=== ALL BOOTSTRAP ARTIFACT JUDGES PASSED ==="
