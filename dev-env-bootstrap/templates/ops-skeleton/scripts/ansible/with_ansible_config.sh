#!/usr/bin/env bash
# Wrapper enforcing explicit Ansible config selection and non-interactive execution.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
OPS_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd -P)"

if [[ -z "${ANSIBLE_CONFIG:-}" ]]; then
  if [[ -f "${OPS_ROOT}/ansible.local.cfg" ]]; then
    export ANSIBLE_CONFIG="${OPS_ROOT}/ansible.local.cfg"
  else
    export ANSIBLE_CONFIG="${OPS_ROOT}/ansible.cfg"
  fi
fi

exec "$@"
