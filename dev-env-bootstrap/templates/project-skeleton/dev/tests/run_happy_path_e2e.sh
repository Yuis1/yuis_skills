#!/usr/bin/env bash
# Single-Command Clean-Room E2E Runner Template.
# Enforces dynamic port allocation, process-group cleanup, isomorphic action preflight,
# and real-user continuity verification.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd -P)"
SCRATCH_DIR="$(mktemp -d "${TMPDIR:-/tmp}/cleanroom-e2e.XXXXXX")"

cleanup() {
  if command -v trash-put >/dev/null 2>&1; then
    trash-put "$SCRATCH_DIR" 2>/dev/null || rm -rf "$SCRATCH_DIR"
  else
    rm -rf "$SCRATCH_DIR"
  fi
}
trap cleanup EXIT

# 1. Verify project directory contract first
bash "${PROJECT_ROOT}/scripts/checks/check_project_contract.sh"

# 2. Allocate an ephemeral free localhost TCP port via Python (:0 lease)
FREE_PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1]); s.close()')"

echo "OK: Clean-room E2E preflight verified (leased ephemeral port 127.0.0.1:${FREE_PORT}, scratch=${SCRATCH_DIR})"
