#!/usr/bin/env bash
# Scaffold a green-field engineering project enforcing the canonical multi-agent
# directory contract (0_product, 1_dev, 2_operation, DIRECTORY_CONVENTIONS.md,
# packages/contracts, apps, services, deploy, dev/tests, scripts, .local-secrets,
# AGENTS.md, BACKLOG.md).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
SKILL_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd -P)"
TEMPLATE_PROJECT="${SKILL_ROOT}/templates/project-skeleton"

PROJECT_DIR=""
STACK="fullstack"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --project)
      PROJECT_DIR="$2"
      shift 2
      ;;
    --stack)
      STACK="$2"
      shift 2
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 2
      ;;
  esac
done

if [[ -z "$PROJECT_DIR" ]]; then
  echo "Usage: $0 --project <absolute-path> [--stack fullstack|service|web]" >&2
  exit 2
fi

case "$PROJECT_DIR" in
  *" "*|*/Desktop*|*/Downloads*|/tmp/*)
    echo "ERR_UNSAFE_PROJECT_PATH: Do not create projects in Desktop, Downloads, /tmp, or paths with spaces: ${PROJECT_DIR}" >&2
    exit 1
    ;;
esac

mkdir -p \
  "${PROJECT_DIR}/.local-secrets" \
  "${PROJECT_DIR}/0_product/00_strategy" \
  "${PROJECT_DIR}/0_product/01_research/user-research" \
  "${PROJECT_DIR}/0_product/01_research/competitors" \
  "${PROJECT_DIR}/0_product/02_prd/platform" \
  "${PROJECT_DIR}/0_product/02_prd/releases" \
  "${PROJECT_DIR}/0_product/03_design/ia" \
  "${PROJECT_DIR}/0_product/03_design/ui_ux" \
  "${PROJECT_DIR}/0_product/03_design/prototypes" \
  "${PROJECT_DIR}/0_product/04_content" \
  "${PROJECT_DIR}/0_product/05_go_to_market/evidence" \
  "${PROJECT_DIR}/0_product/archive" \
  "${PROJECT_DIR}/1_dev/00_system_architecture/decisions" \
  "${PROJECT_DIR}/1_dev/00_system_architecture/diagrams" \
  "${PROJECT_DIR}/1_dev/00_system_architecture/context" \
  "${PROJECT_DIR}/1_dev/01_plans" \
  "${PROJECT_DIR}/1_dev/02_specs/00_backlog" \
  "${PROJECT_DIR}/1_dev/02_specs/01_todo" \
  "${PROJECT_DIR}/1_dev/02_specs/02_doing" \
  "${PROJECT_DIR}/1_dev/02_specs/03_testing" \
  "${PROJECT_DIR}/1_dev/02_specs/04_done" \
  "${PROJECT_DIR}/1_dev/02_specs/99_failed" \
  "${PROJECT_DIR}/1_dev/02_specs/template" \
  "${PROJECT_DIR}/1_dev/03_collaboration" \
  "${PROJECT_DIR}/1_dev/04_verification/evidence" \
  "${PROJECT_DIR}/1_dev/04_verification/pitfalls" \
  "${PROJECT_DIR}/1_dev/archive" \
  "${PROJECT_DIR}/2_operation/01_branding/logo" \
  "${PROJECT_DIR}/2_operation/02_content" \
  "${PROJECT_DIR}/2_operation/03_media_assets" \
  "${PROJECT_DIR}/2_operation/04_legal_admin" \
  "${PROJECT_DIR}/2_operation/05_analytics/feedback" \
  "${PROJECT_DIR}/2_operation/05_analytics/monthly" \
  "${PROJECT_DIR}/2_operation/06_runbooks" \
  "${PROJECT_DIR}/packages/contracts" \
  "${PROJECT_DIR}/apps/web" \
  "${PROJECT_DIR}/apps/mobile" \
  "${PROJECT_DIR}/services/core" \
  "${PROJECT_DIR}/services/agent-runtime" \
  "${PROJECT_DIR}/deploy" \
  "${PROJECT_DIR}/dev/tests" \
  "${PROJECT_DIR}/scripts/checks" \
  "${PROJECT_DIR}/scripts/ports" \
  "${PROJECT_DIR}/scripts/local"

chmod 700 "${PROJECT_DIR}/.local-secrets"

for keep_dir in \
  "${PROJECT_DIR}/0_product/00_strategy" \
  "${PROJECT_DIR}/0_product/01_research/user-research" \
  "${PROJECT_DIR}/0_product/01_research/competitors" \
  "${PROJECT_DIR}/0_product/02_prd/platform" \
  "${PROJECT_DIR}/0_product/02_prd/releases" \
  "${PROJECT_DIR}/0_product/03_design/ia" \
  "${PROJECT_DIR}/0_product/03_design/ui_ux" \
  "${PROJECT_DIR}/0_product/03_design/prototypes" \
  "${PROJECT_DIR}/0_product/04_content" \
  "${PROJECT_DIR}/0_product/05_go_to_market/evidence" \
  "${PROJECT_DIR}/0_product/archive" \
  "${PROJECT_DIR}/1_dev/00_system_architecture/decisions" \
  "${PROJECT_DIR}/1_dev/00_system_architecture/diagrams" \
  "${PROJECT_DIR}/1_dev/00_system_architecture/context" \
  "${PROJECT_DIR}/1_dev/01_plans" \
  "${PROJECT_DIR}/1_dev/02_specs/00_backlog" \
  "${PROJECT_DIR}/1_dev/02_specs/01_todo" \
  "${PROJECT_DIR}/1_dev/02_specs/02_doing" \
  "${PROJECT_DIR}/1_dev/02_specs/03_testing" \
  "${PROJECT_DIR}/1_dev/02_specs/04_done" \
  "${PROJECT_DIR}/1_dev/02_specs/99_failed" \
  "${PROJECT_DIR}/1_dev/04_verification/evidence" \
  "${PROJECT_DIR}/1_dev/04_verification/pitfalls" \
  "${PROJECT_DIR}/1_dev/archive" \
  "${PROJECT_DIR}/2_operation/01_branding/logo" \
  "${PROJECT_DIR}/2_operation/02_content" \
  "${PROJECT_DIR}/2_operation/03_media_assets" \
  "${PROJECT_DIR}/2_operation/04_legal_admin" \
  "${PROJECT_DIR}/2_operation/05_analytics/feedback" \
  "${PROJECT_DIR}/2_operation/05_analytics/monthly" \
  "${PROJECT_DIR}/2_operation/06_runbooks" \
  "${PROJECT_DIR}/apps/web" \
  "${PROJECT_DIR}/apps/mobile" \
  "${PROJECT_DIR}/services/core" \
  "${PROJECT_DIR}/services/agent-runtime" \
  "${PROJECT_DIR}/scripts/ports" \
  "${PROJECT_DIR}/scripts/local"; do
  touch "${keep_dir}/.gitkeep"
done

if [[ -d "$TEMPLATE_PROJECT" ]]; then
  cp -rn "${TEMPLATE_PROJECT}/." "${PROJECT_DIR}/"
  cp -r "${TEMPLATE_PROJECT}/.gitignore" "${PROJECT_DIR}/.gitignore" 2>/dev/null || true
  cp -rn "${TEMPLATE_PROJECT}/.local-secrets/." "${PROJECT_DIR}/.local-secrets/" 2>/dev/null || true
fi

chmod +x "${PROJECT_DIR}/dev/tests/"*.sh "${PROJECT_DIR}/scripts/checks/"*.sh 2>/dev/null || true

echo "OK: Project directory contract initialized at ${PROJECT_DIR} (stack=${STACK})"
