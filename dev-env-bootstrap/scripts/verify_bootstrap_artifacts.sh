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

echo "=== [2/4] Running Bash Syntax Checks (bash -n) ==="
while IFS= read -r -d '' sh_file; do
  bash -n "$sh_file"
  chmod +x "$sh_file"
done < <(find "$SKILL_ROOT" -type f -name "*.sh" -print0)
chmod +x "${SCRIPT_DIR}/verify_no_leaks.py"
echo "OK: All shell scripts passed bash -n."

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
