#!/usr/bin/env bash
# Static architecture and directory contract guardrail for green-field projects.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd -P)"

REQUIRED_PATHS=(
  "AGENTS.md"
  "BACKLOG.md"
  "DIRECTORY_CONVENTIONS.md"
  "README.md"
  ".gitignore"
  "0_product"
  "0_product/00_strategy"
  "0_product/01_research"
  "0_product/02_prd/platform"
  "0_product/02_prd/releases"
  "0_product/03_design"
  "0_product/04_content"
  "0_product/05_go_to_market"
  "1_dev"
  "1_dev/00_system_architecture"
  "1_dev/01_plans"
  "1_dev/02_specs/00_backlog"
  "1_dev/02_specs/01_todo"
  "1_dev/02_specs/02_doing"
  "1_dev/02_specs/03_testing"
  "1_dev/02_specs/04_done"
  "1_dev/02_specs/99_failed"
  "1_dev/02_specs/template/SPEC-0000-template.md"
  "1_dev/03_collaboration/PROJECT_SEED.md"
  "1_dev/03_collaboration/PROJECT_TIMELINE.md"
  "1_dev/04_verification"
  "2_operation"
  "2_operation/01_branding"
  "2_operation/02_content"
  "2_operation/03_media_assets"
  "2_operation/04_legal_admin"
  "2_operation/05_analytics"
  "2_operation/06_runbooks"
  "packages/contracts"
  "apps"
  "services"
  "deploy"
  "dev/tests"
  ".local-secrets"
)

for rel in "${REQUIRED_PATHS[@]}"; do
  if [[ ! -e "${PROJECT_ROOT}/${rel}" ]]; then
    echo "FAIL: Missing required project contract path: ${rel}" >&2
    exit 1
  fi
done

# Forbid legacy dual-track require/ directory at project root
if [[ -e "${PROJECT_ROOT}/require" || -e "${PROJECT_ROOT}/0_require" ]]; then
  echo "FAIL: Legacy dual-track require/ directory detected at project root; use 0_product/ and 1_dev/02_specs/." >&2
  exit 1
fi

echo "OK: Project directory contract verified at ${PROJECT_ROOT}"
