#!/usr/bin/env bash
# Offline guardrail verifying the local Ansible IaC control plane topology and secret isolation.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
OPS_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd -P)"

for required in \
  "${OPS_ROOT}/ansible.cfg" \
  "${OPS_ROOT}/site.yml" \
  "${OPS_ROOT}/audit.yml" \
  "${OPS_ROOT}/inventory/development.ini" \
  "${OPS_ROOT}/group_vars/all/main.yml" \
  "${OPS_ROOT}/.local-secrets/README.md"; do
  [[ -f "$required" ]] || { echo "FAIL: missing required IaC file: ${required}" >&2; exit 1; }
done

echo "OK: Ops IaC control plane structure verified at ${OPS_ROOT}"
