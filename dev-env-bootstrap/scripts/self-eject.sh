#!/usr/bin/env bash
# Self-eject dev-env-bootstrap from daily skill discovery roots (~/.agents/skills,
# ~/.claude/skills, ~/.codebuddy/skills, ~/.gemini/config/skills) after archiving
# a reusable copy into <WORKSPACE_ROOT>/ops/bootstrap/dev-env-bootstrap.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
SKILL_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd -P)"
WORKSPACE_ROOT="${HOME}/dev/main"
DRY_RUN=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --workspace)
      WORKSPACE_ROOT="$2"
      shift 2
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 2
      ;;
  esac
done

ARCHIVE_DEST="${WORKSPACE_ROOT}/ops/bootstrap/dev-env-bootstrap"

if [[ "$DRY_RUN" -eq 0 ]]; then
  mkdir -p "${WORKSPACE_ROOT}/ops/bootstrap"
  if [[ "$SKILL_ROOT" != "$ARCHIVE_DEST" ]]; then
    mkdir -p "$ARCHIVE_DEST"
    cp -R "${SKILL_ROOT}/." "$ARCHIVE_DEST/"
  fi
fi

DISCOVERY_LINKS=(
  "${HOME}/.agents/skills/dev-env-bootstrap"
  "${HOME}/.claude/skills/dev-env-bootstrap"
  "${HOME}/.codebuddy/skills/dev-env-bootstrap"
  "${HOME}/.gemini/config/skills/dev-env-bootstrap"
)

REMOVED=0
for link_path in "${DISCOVERY_LINKS[@]}"; do
  if [[ -L "$link_path" ]]; then
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "DRY_RUN: would unlink ${link_path}"
    else
      if command -v trash-put >/dev/null 2>&1; then
        trash-put "$link_path"
      else
        rm -f "$link_path"
      fi
      echo "Unlinked bootstrap skill from daily discovery: ${link_path}"
    fi
    REMOVED=$((REMOVED + 1))
  fi
done

echo "OK: dev-env-bootstrap archived to ${ARCHIVE_DEST} (removed ${REMOVED} active discovery symlink(s))."
