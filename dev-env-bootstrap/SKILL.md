---
name: dev-env-bootstrap
description: Bootstrap a multi-agent integrated development environment across Linux and Windows (PowerShell 7, Git Bash, WSL2), domestic mirrors, split-tunnel proxies (ShellCrash, v2rayA, v2rayN), Coding Agents, Paseo daemon with password security, mobile Tailscale or official relay pairing, local Ansible IaC control plane, and canonical project directory contracts. Run during initial machine setup only; self-ejects after verification.
---

[English](SKILL.md) | [简体中文](SKILL.zh-CN.md)

# Multi-Agent Development Environment Bootstrap Wizard

This skill is a **`bootstrap-only`** orchestrator and wizard toolkit. It transforms a bare Linux or Windows workstation into a multi-agent development environment governed by a local Infrastructure-as-Code (`Ansible`) control plane and a clean workspace directory contract. Once all stages pass live protocol probes, the skill unlinks itself from everyday agent discovery paths (`~/.agents/skills` and `~/.claude/skills`) so routine coding sessions carry zero bootstrap context overhead.

## Security and Out-of-Band Secret Boundary

- **Zero In-Chat Credentials:** Never ask the user to paste passwords, API keys, proxy subscription URLs, or Tailscale auth keys into the LLM chat prompt. Always invoke `scripts/bootstrap-wizard.sh` (or `scripts/bootstrap-wizard.ps1` on Windows) in an interactive terminal so secrets are captured via hidden `ask_secret` prompts and written directly to `0600` files under `<WORKSPACE_ROOT>/ops/.local-secrets/`.
- **Loopback and Tailscale Listener Boundary:** Paseo and agent control planes bind strictly to loopback (`127.0.0.1`, `::1`) and, when remote mobile access is enabled via Tailscale, the host's active `tailscale0` IPv4 address (`100.x.y.z`). Never bind agent control planes to `0.0.0.0`, `::`, or unauthenticated LAN interfaces.
- **Recovery-First Deletion:** Install and enforce `trash-cli` and Destructive Command Guard (`dcg`) before running automated convergence scripts. Never alias `rm` to `trash`; call `trash-put` explicitly.

## Strict Bootstrap Dependency Order

Execute initialization strictly along the causal dependency chain below. Never invert stages (for example, never install npm/pip runtimes before domestic mirrors, never start Paseo daemon before Coding Agent CLIs exist on `PATH`, and never bind Paseo to Tailscale before `tailscale0` holds an IPv4 address). See [references/BOOTSTRAP_DAG.md](references/BOOTSTRAP_DAG.md) for the full dependency graph and stage invariants.

1. **Stage 0 — OS Shell, Terminal & Safety Guardrails:**
   - **Windows:** verify or upgrade to **PowerShell 7 (`pwsh`)** and **Git for Windows (`Git Bash`)** (plus optional `WSL2`), enforce UTF-8 without BOM, `core.autocrlf=false`, `core.longpaths=true`, and OpenSSH agent startup.
   - **Linux:** verify base packages (`curl`, `git`, `python3`, `jq`, `unzip`, `systemd`), install `trash-cli`, and deploy `dcg` guardrails.
2. **Stage 1 — Domestic Package Mirrors First, Split-Tunnel Proxy Second:**
   - **1A (Domestic Mirrors):** configure system and language mirrors (`apt`/`winget`, `npm`, `pip`/`uv`, `cargo`, `GOPROXY`, Docker registry mirrors, Flutter mirror) first so base runtimes download at full domestic speed without waiting for a proxy.
   - **1B (Split-Tunnel Proxy):** guide installation and subscription import for **ShellCrash** or **v2rayA** on Linux, or **v2rayN** (TUN mode or LAN port sharing for WSL2 and Git Bash) on Windows. Verify split routing: domestic mirrors connect directly, while overseas AI and GitHub endpoints handshake through the proxy.
3. **Stage 2 — Canonical Workspace Topology & Local Ansible IaC Skeleton:**
   - Establish the clean workspace root (`~/dev/<namespace>` on Linux/macOS or `D:\dev\<namespace>` on Windows) instead of building inside `Desktop`, `Downloads`, `/tmp`, or paths containing spaces or non-ASCII characters.
   - Run `scripts/init-workspace-contract.sh` to create the centralized worktree pool (`~/dev/<namespace>/.worktrees`), the local Ansible control plane (`~/dev/<namespace>/ops` copied from `templates/ops-skeleton/`), and `.local-secrets/` (`0700` directory with `*.example` templates).
   - Optionally run `scripts/init-project-skeleton.sh` to initialize a new project matching the canonical multi-agent project directory contract (`0_product/`, `1_dev/`, `2_operation/`, `DIRECTORY_CONVENTIONS.md`, `packages/contracts/`, `apps/`, `services/`, `deploy/`, `dev/tests/`, `AGENTS.md`, `BACKLOG.md`). See [references/WORKSPACE_CONTRACT.md](references/WORKSPACE_CONTRACT.md).
4. **Stage 3 — Core Runtimes, Coding Agent CLIs & Shared Assets:**
   - Install user-scoped Node.js (`~/.local` npm prefix or `nvm`) and Python `uv` using the Stage 1A mirrors.
   - Install selected Coding Agent CLIs onto `~/.local/bin`: **Codex CLI** (`@openai/codex`), **Claude Code** (`@anthropic-ai/claude-code`), **Pi Coding Agent** (`@earendil-works/pi-coding-agent` + `pi-antigravity`), **Antigravity CLI** (`agy`), **OpenCode** (`opencode` + `@opencode/browse` 0.1.0+ native Rust browser bridge), and **CodeBuddy Code** (`@tencent-ai/codebuddy-code`).
   - Guide out-of-band authentication (OAuth login or API keys in `.local-secrets/agents.env`).
   - Link unified user-level instructions and skills from `<WORKSPACE_ROOT>/skills` to `~/.codex/AGENTS.md`, `~/.claude/CLAUDE.md`, `~/.pi/agent/AGENTS.md`, `~/.config/opencode/AGENTS.md`, `~/.gemini/AGENTS.md`, `~/.codebuddy/CODEBUDDY.md`, `~/.agents/skills`, and `~/.claude/skills`.
5. **Stage 4 — Overlay Network (`Tailscale`) or Official Relay Selection:**
   - **Path A (Recommended — Tailscale Direct/Mesh):** install Tailscale (`tailscaled`), authenticate (`tailscale up`), fix the UDP port for NAT traversal, and verify `tailscale0` holds a `100.x.y.z` IPv4 address before Stage 5 binds Paseo.
   - **Path B (Fallback — Official Relay):** when the user declines Tailscale, keep Paseo bound strictly to `127.0.0.1` and enable Paseo's encrypted official relay mode for mobile pairing.
6. **Stage 5 — Paseo Daemon Service, Password Hardening & Mobile Pairing:**
   - Install `@getpaseo/cli` (`~/.local/bin/paseo`) after Stage 3 agent binaries are already resolvable on `PATH`.
   - Capture the Paseo connection password via hidden input, write `~/.paseo/config.json` (`0600`) with explicit listener addresses (`127.0.0.1` plus `tailscale0` IP if Path A) and `auth.password`, and start the supervised `paseo` service.
   - Guide mobile phone setup (install Tailscale App and Paseo App on iOS/Android; connect via `<TAILSCALE_IP>:6768` + password under Path A, or via official relay pairing URL + password under Path B).
7. **Stage 6 — Ansible IaC Convergence, End-to-End Doctor Judge & Self-Ejection:**
   - Record host variables in `<WORKSPACE_ROOT>/ops/inventory/development.ini` and `group_vars/all/main.yml`, and verify `ansible-playbook --syntax-check`.
   - Execute the independent outside judge `scripts/env_doctor_probe.sh` (or `scripts/env_doctor_probe.ps1`).
   - Once all checks pass, execute `scripts/self-eject.sh` to archive this bootstrap skill inside `<WORKSPACE_ROOT>/ops/bootstrap/dev-env-bootstrap` and remove its symlink from `~/.agents/skills` and `~/.claude/skills`.

## Interactive Execution Entry Points

Run the interactive wizard and diagnostic probes directly from the skill directory:

```bash
# 1. Launch the interactive human-in-the-loop setup wizard (Stage 0 -> Stage 6 in causal order):
bash scripts/bootstrap-wizard.sh --workspace "$HOME/dev/main"

# 2. (Optional standalone) Initialize workspace root and local Ansible ops control plane directly:
bash scripts/init-workspace-contract.sh --workspace "$HOME/dev/main" --namespace "main"

# 3. Scaffold a new project with the canonical multi-agent directory contract:
bash scripts/init-project-skeleton.sh --project "$HOME/dev/main/my-app" --stack fullstack

# 4. Run the independent end-to-end protocol judge (non-interactive outside judge):
bash scripts/env_doctor_probe.sh --workspace "$HOME/dev/main" --json

# 5. After all probes pass, self-eject this bootstrap skill from daily skill discovery:
bash scripts/self-eject.sh --workspace "$HOME/dev/main"
```

On Windows PowerShell 7 (`pwsh`):

```powershell
pwsh -ExecutionPolicy Bypass -File .\scripts\bootstrap-wizard.ps1 -WorkspaceRoot "D:\dev\main"
pwsh -ExecutionPolicy Bypass -File .\scripts\env_doctor_probe.ps1 -WorkspaceRoot "D:\dev\main" -Json
```

## Outside Judge Verification

Never certify environment readiness through narrative self-assessment. Every run must be judged by:

1. **Runtime Protocol Probe:** `scripts/env_doctor_probe.sh` (or `.ps1`) verifying workspace permissions, mirror latency, proxy split-tunnel TLS handshake, agent CLI versions and provider registration, Paseo listener binding (`127.0.0.1` / `tailscale0`, zero `0.0.0.0` exposure), password challenge enforcement, and Ansible syntax.
2. **Artifact & Leak Judge (for skill maintainers):** `python3 scripts/verify_no_leaks.py` and `bash scripts/verify_bootstrap_artifacts.sh` ensuring zero leaked host PII/keys and 100% syntax validity across all bundled scripts and templates.

## Progressive Disclosure References

- Read [references/BOOTSTRAP_DAG.md](references/BOOTSTRAP_DAG.md) when planning or resuming stages across Linux, Windows, or WSL2.
- Read [references/WORKSPACE_CONTRACT.md](references/WORKSPACE_CONTRACT.md) when establishing workspace directories, `.worktrees` pools, or green-field project skeletons.
- Read [references/TROUBLESHOOTING.md](references/TROUBLESHOOTING.md) only when a stage probe returns a specific failure code.
