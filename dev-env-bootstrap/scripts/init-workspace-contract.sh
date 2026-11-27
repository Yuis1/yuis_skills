#!/usr/bin/env bash
# Initialize the canonical multi-agent workspace topology, local Ansible IaC skeleton,
# and user-level AGENTS.md / CLAUDE.md / CODEBUDDY.md symlinks.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
SKILL_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd -P)"
REPO_ROOT="$(cd "${SKILL_ROOT}/.." && pwd -P)"

WORKSPACE_ROOT="${HOME}/dev/main"
NAMESPACE="main"
LINK_USER_RULES=1

while [[ $# -gt 0 ]]; do
  case "$1" in
    --workspace)
      WORKSPACE_ROOT="$2"
      shift 2
      ;;
    --namespace)
      NAMESPACE="$2"
      shift 2
      ;;
    --no-link-user-rules)
      LINK_USER_RULES=0
      shift
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 2
      ;;
  esac
done

case "$WORKSPACE_ROOT" in
  *" "*|*/Desktop*|*/Downloads*|/tmp/*)
    echo "ERR_UNSAFE_WORKSPACE_PATH: Refusing to create workspace in Desktop, Downloads, /tmp, or path with spaces: ${WORKSPACE_ROOT}" >&2
    exit 1
    ;;
esac

mkdir -p \
  "${WORKSPACE_ROOT}/.worktrees" \
  "${WORKSPACE_ROOT}/ops/.local-secrets" \
  "${WORKSPACE_ROOT}/skills" \
  "${HOME}/.local/bin"

chmod 700 "${WORKSPACE_ROOT}/ops/.local-secrets"

# Copy the sanitized Ansible IaC control plane skeleton if not already initialized
TEMPLATE_OPS="${SKILL_ROOT}/templates/ops-skeleton"
if [[ -d "$TEMPLATE_OPS" ]]; then
  cp -Rn "${TEMPLATE_OPS}/." "${WORKSPACE_ROOT}/ops/" 2>/dev/null || cp -R "${TEMPLATE_OPS}/." "${WORKSPACE_ROOT}/ops/"
fi

# Enforce Two-Tier Playbook SSOT symlinks (playbooks/group_vars -> ../group_vars)
mkdir -p "${WORKSPACE_ROOT}/ops/playbooks" "${WORKSPACE_ROOT}/ops/group_vars/all" "${WORKSPACE_ROOT}/ops/host_vars"
ln -snf ../group_vars "${WORKSPACE_ROOT}/ops/playbooks/group_vars"
ln -snf ../host_vars "${WORKSPACE_ROOT}/ops/playbooks/host_vars"

# Write workspace contract README at the workspace root if absent
if [[ ! -f "${WORKSPACE_ROOT}/README.md" ]]; then
  cat > "${WORKSPACE_ROOT}/README.md" <<EOF
# Workspace Root (${NAMESPACE})

Canonical multi-agent development workspace governed by \`ops/\` (local Ansible IaC control plane).

## Directory Contract

- \`.worktrees/\`: Centralized ephemeral Git worktrees for parallel agent task contracts (\`<project>-<slice>\`).
- \`ops/\`: Personal Ansible IaC control plane and \`.local-secrets/\` (\`0700\`) credential boundary.
- \`skills/\`: Shared Agent Skills and authoritative user-level \`AGENTS.md\`.
- \`<project>/\`: Mainline project repositories initialized via \`init-project-skeleton.sh\`.
EOF
fi

# Link user-level AGENTS.md across all supported coding agents if requested and inside a real HOME
if [[ "$LINK_USER_RULES" -eq 1 && -f "${REPO_ROOT}/AGENTS.md" ]]; then
  mkdir -p \
    "${HOME}/.codex" \
    "${HOME}/.claude" \
    "${HOME}/.pi/agent" \
    "${HOME}/.config/opencode" \
    "${HOME}/.gemini" \
    "${HOME}/.codebuddy" \
    "${HOME}/.agents/skills" \
    "${HOME}/.claude/skills"

  [[ -e "${HOME}/.codex/AGENTS.md" ]] || ln -s "${REPO_ROOT}/AGENTS.md" "${HOME}/.codex/AGENTS.md"
  [[ -e "${HOME}/.claude/CLAUDE.md" ]] || ln -s "${HOME}/.codex/AGENTS.md" "${HOME}/.claude/CLAUDE.md"
  [[ -e "${HOME}/.pi/agent/AGENTS.md" ]] || ln -s "${HOME}/.codex/AGENTS.md" "${HOME}/.pi/agent/AGENTS.md"
  [[ -e "${HOME}/.config/opencode/AGENTS.md" ]] || ln -s "${HOME}/.codex/AGENTS.md" "${HOME}/.config/opencode/AGENTS.md"
  [[ -e "${HOME}/.gemini/AGENTS.md" ]] || ln -s "${HOME}/.codex/AGENTS.md" "${HOME}/.gemini/AGENTS.md"
  [[ -e "${HOME}/.codebuddy/CODEBUDDY.md" ]] || ln -s "${HOME}/.codex/AGENTS.md" "${HOME}/.codebuddy/CODEBUDDY.md"
fi

echo "OK: Workspace contract initialized at ${WORKSPACE_ROOT}"
