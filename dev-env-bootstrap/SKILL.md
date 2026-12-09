---
name: dev-env-bootstrap
description: Bootstrap a multi-agent integrated development environment across Linux and Windows (PowerShell 7, Git Bash, WSL2), domestic mirrors, split-tunnel proxies (ShellCrash, v2rayA, v2rayN), Coding Agents, optional Orca (recommended) and/or Paseo control planes with strict private-bind, telemetry-off, and Tailscale-first defaults, Tailscale overlay networking, local Ansible IaC control plane, and canonical project directory contracts. Run during initial machine setup only; self-ejects after verification.
---

[English](SKILL.md) | [简体中文](SKILL.zh-CN.md)

# Multi-Agent Development Environment Bootstrap Wizard

This skill is a **`bootstrap-only`** orchestrator and wizard toolkit. It transforms a bare Linux or Windows workstation into a multi-agent development environment governed by a local Infrastructure-as-Code (`Ansible`) control plane and a clean workspace directory contract. Once all stages pass live protocol probes, the skill unlinks itself from everyday agent discovery paths (`~/.agents/skills` and `~/.claude/skills`) so routine coding sessions carry zero bootstrap context overhead.

## Security and Out-of-Band Secret Boundary

- **Zero In-Chat Credentials:** Never ask the user to paste passwords, API keys, proxy subscription URLs, or Tailscale auth keys into the LLM chat prompt. Always invoke `scripts/bootstrap-wizard.sh` (or `scripts/bootstrap-wizard.ps1` on Windows) in an interactive terminal so secrets are captured via hidden `ask_secret` prompts and written directly to `0600` files under `<WORKSPACE_ROOT>/ops/.local-secrets/`.
- **Private Listener, Telemetry-Off & Single-Authoritative Isolation Boundary:** Bind Orca and Paseo strictly to loopback (`127.0.0.1`, `::1`) or active `tailscale0` IPv4 (`100.x.y.z`)—never `0.0.0.0`, `::`, or open LAN interfaces. For Orca, enforce `--refuse-public`, `--no-pairing`, `ORCA_TELEMETRY_DISABLED=1`, `DO_NOT_TRACK=1`, isolated `ORCA_USER_DATA_PATH=~/.local/share/orca-server` (authoritative server) vs thin-client Desktop (`~/.config/orca`, `activeRuntimeEnvironmentId` pinned to the paired server, `0` active inbound `pairingReach == "network"` devices so Desktop stays on `127.0.0.1`), pair mobile strictly to headless `orca-server` (`<TAILSCALE_IPV4>:6867`, `--refuse-public`), allow optional official Orca account sign-in while keeping local `gh`/`glab` CLIs for Git, converge `mobilePairingConnectionMode` to `local-only` (Tailscale/LAN direct instead of Orca Relay), and on Linux keep `/usr/bin/orca` (GNOME screen reader) untouched by using `orca-linux.AppImage`/`orca-ide` and `orca-server-cli`.
- **Recovery-First Deletion:** Install and enforce `trash-cli` and Destructive Command Guard (`dcg`) before running automated convergence scripts. Never alias `rm` to `trash`; call `trash-put` explicitly.

## Strict Bootstrap Dependency Order

Execute initialization strictly along the causal dependency chain below. Never invert stages (for example, never install npm/pip runtimes before domestic mirrors, never start Orca or Paseo before Coding Agent CLIs exist on `PATH`, and never bind Orca or Paseo to Tailscale before `tailscale0` holds an IPv4 address). See [references/BOOTSTRAP_DAG.md](references/BOOTSTRAP_DAG.md) for the full dependency graph and stage invariants.

1. **Stage 0 — OS Shell, Terminal & Safety Guardrails:**
   - **Windows:** verify or upgrade to **PowerShell 7 (`pwsh`)** and **Git for Windows (`Git Bash`)** (plus optional `WSL2`), enforce UTF-8 without BOM, `core.autocrlf=false`, `core.longpaths=true`, and OpenSSH agent startup.
   - **Linux:** verify base packages (`curl`, `git`, `python3`, `jq`, `unzip`, `systemd`), install `trash-cli`, and deploy `dcg` guardrails.
2. **Stage 1 — Domestic Package Mirrors First, Split-Tunnel Proxy Second:**
   - **1A (Domestic Mirrors):** configure system and language mirrors (`apt`/`winget`, `npm`, `pip`/`uv`, `cargo`, `GOPROXY`, Docker registry mirrors, Flutter mirror) first so base runtimes download at full domestic speed without waiting for a proxy.
   - **1B (Split-Tunnel Proxy):** guide installation and subscription import for **ShellCrash** or **v2rayA** on Linux, or **v2rayN** (TUN mode or LAN port sharing for WSL2 and Git Bash) on Windows. Verify split routing: domestic mirrors connect directly, while overseas AI and GitHub endpoints handshake through the proxy (and add internal/private Git domains such as `git.internal.example` to `NO_PROXY`).
3. **Stage 2 — Canonical Workspace Topology & Local Ansible IaC Skeleton:**
   - Establish the clean workspace root (`~/dev/<namespace>` on Linux/macOS or `D:\dev\<namespace>` on Windows) instead of building inside `Desktop`, `Downloads`, `/tmp`, or paths containing spaces or non-ASCII characters.
   - Run `scripts/init-workspace-contract.sh` to create the centralized worktree pool (`~/dev/<namespace>/.worktrees`), the local Ansible control plane (`~/dev/<namespace>/ops` copied from `templates/ops-skeleton/`), and `.local-secrets/` (`0700` directory with `*.example` templates).
   - Optionally run `scripts/init-project-skeleton.sh` to initialize a new project matching the canonical multi-agent project directory contract (`0_product/`, `1_dev/`, `2_operation/`, `DIRECTORY_CONVENTIONS.md`, `packages/contracts/`, `apps/`, `services/`, `deploy/`, `dev/tests/`, `AGENTS.md`, `BACKLOG.md`). See [references/WORKSPACE_CONTRACT.md](references/WORKSPACE_CONTRACT.md).
4. **Stage 3 — Core Runtimes, Coding Agent CLIs & Shared Assets:**
   - Install user-scoped Node.js (`~/.local` npm prefix or `nvm`) and Python `uv` using the Stage 1A mirrors.
   - Install selected Coding Agent CLIs onto `~/.local/bin`: **Codex CLI** (`@openai/codex`), **Claude Code** (`@anthropic-ai/claude-code`), **Pi Coding Agent** (`@earendil-works/pi-coding-agent`), **Antigravity CLI** (`agy`), **OpenCode** (`opencode` + `@opencode/browse` 0.1.0+ native Rust browser bridge), and **CodeBuddy Code** (`@tencent-ai/codebuddy-code`).
   - Guide out-of-band authentication (OAuth login or API keys in `.local-secrets/agents.env`).
   - Link unified user-level instructions and skills from `<WORKSPACE_ROOT>/skills` to `~/.codex/AGENTS.md`, `~/.claude/CLAUDE.md`, `~/.pi/agent/AGENTS.md`, `~/.config/opencode/AGENTS.md`, `~/.gemini/AGENTS.md`, `~/.codebuddy/CODEBUDDY.md`, `~/.agents/skills`, and `~/.claude/skills`.
5. **Stage 4 — Overlay Network (`Tailscale`), Loopback, or Paseo Official Relay:**
   - **Path A (Recommended for cross-device / mobile access — Tailscale Direct/Mesh):** install Tailscale (`tailscaled`), authenticate (`tailscale up`), fix the UDP port for NAT traversal, and verify `tailscale0` holds a `100.x.y.z` IPv4 address before Stage 5 binds Orca or Paseo to Tailscale.
   - **Loopback or Path B (Single-workstation Orca / Paseo Official Relay):** single-workstation Orca runs locally on `127.0.0.1` (`loopback` mode) without requiring Tailscale or any cloud relay; if using Paseo without Tailscale, bind `127.0.0.1` and enable Paseo's encrypted official relay mode for mobile pairing.
6. **Stage 5 — Optional Agent Control Plane (Orca Recommended, Paseo Optional):**
   - Select `CONTROL_PLANE_CHOICE` after Stage 3 CLIs are on `PATH`: **`orca`** (recommended), **`paseo`** (optional), **`both`** (ports `6867` + `6768`), or **`none`** (CLI-only).
   - **Orca (Recommended):** install Linux Desktop via the official rootless `orca-linux.AppImage` from [Orca Releases](https://github.com/stablyai/orca/releases) at user-writable `~/.local/opt/orca/orca-linux.AppImage` (`0755`, enabling zero-`sudo` auto-updates with `libfuse2t64`/`libfuse2`, `libsecret-tools` / `secret-tool` for Linux Antigravity keyring lookups, and `/etc/apparmor.d/orca-appimage` when `apparmor_restrict_unprivileged_userns=1`) wrapped by fail-open `~/.local/bin/orca-desktop-launch`, and/or headless `orca-server` (`~/.local/bin/orca-server-cli`, port `6867`, `KillMode=process`, `ORCA_SERVE_APPIMAGE`, `libsecret-tools`, `orca-server.service` with `--supervise --no-pairing --bind <IP> --pairing-address <IP> --port 6867 --refuse-public`). Inject fail-open proxy + `NO_PROXY` (covering `100.64.0.0/10`, `.ts.net`, and internal Git domains) plus `NODE_USE_ENV_PROXY=1` into both Desktop and `orca-server.service` so auto-updates and local/remote Coding Agents (`agy acp`, `codex`, `claude`) work reliably. Keep telemetry hard-blocked (`ORCA_TELEMETRY_DISABLED=1`, `DO_NOT_TRACK=1`) while allowing optional official Orca account sign-in; follow the **Single-Authoritative Server + Thin-Client Desktop** topology: store all repos/worktrees (`--external-worktree-visibility show`) and chats only in `orca-server`, keep Desktop (`~/.config/orca`) at `0` local repos/chats (wait `3s` debounce after `project setup-delete` / `project remove` before closing the loopback serve daemon), pair local and peer `orca-server` hosts including self (`<TAILSCALE_IPV4>:6867`) via `orca-server-cli pair --address <TAILSCALE_IPV4> --rotate --json` + `ORCA_USER_DATA_PATH="$HOME/.config/orca" orca-server-cli environment add --name <host> --pairing-code <url> --json` (initialize unattended Linux desktops once under `xvfb-run -a` inheriting D-Bus/XDG env before pairing; `--no-pairing` only suppresses startup offers), and run `orca-set-mobile-connection-mode.py` to converge `mobilePairingConnectionMode` to `local-only` (custom address `null`) plus `activeRuntimeEnvironmentId` via `orca_desktop_default_runtime_environment_name` (`--default-environment-name`) since `Local Linux` cannot be hidden in Desktop UI. Pair mobile clients directly via `orca-server-cli pair --mobile --address <TAILSCALE_IPV4>` (`local-only`) to each headless `orca-server`, **never** to thin-client Desktop (`~/.config/orca`) and **never** via Desktop-hub promotion (`pairing.delegatedMobileDevice.createOffer`)—inbound `pairingReach == "network"` devices on Desktop widen its embedded WebSocket to `0.0.0.0:6768`, sync `mobile.desktop-relay.v1` + `pairing.delegatedMobileDevice.sync` (`parentDeviceId`) duplicate nested hosts, and leave promoted devices with `forkedFrom` that cascade-revoke under `revokeDevicesNow` when Desktop is detached. When adopting external chat histories, send full `clientCapabilities` including `agentSession.create.message.v1` in `e2ee_auth` over E2EE WebSocket so sessions adopt `atRest` (`runtimeFence == 1`) without Fence-1 `agent_session_provider_handle_invalid` collisions, and skip providers with `transcriptImport: null` (such as `codebuddy`). Globally install the 5 curated official skills verbatim (`orca-cli` including built-in browser, `orca-computer-use`, `orchestration`, `orca-emulator`, `orca-emulator-android`) via `skills install`, and optionally copy `templates/orca/orca.yaml.example` for worktree setup/archive hooks.
   - **Paseo (Optional):** install `@getpaseo/cli` (`~/.local/bin/paseo`), capture a hidden password hashed with `bcrypt` cost `12`, write `0600` `~/.paseo/config.json` with string `daemon.listen` (`127.0.0.1` or `tailscale0` IP, port `6768`) + `auth.password`, start `paseo.service`, and pair mobile.
7. **Stage 6 — Ansible IaC Convergence, End-to-End Doctor Judge & Self-Ejection:**
   - Record host variables (including `ops_control_plane_choice`, `ops_enable_orca_desktop`, `ops_enable_orca_server`, `ops_enable_paseo_daemon`) in `<WORKSPACE_ROOT>/ops/host_vars/local-workstation.yml` and `group_vars/all/main.yml`, and verify `ansible-playbook --syntax-check`.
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

1. **Runtime Protocol Probe:** `scripts/env_doctor_probe.sh` (or `.ps1`) verifying workspace permissions, mirror latency, proxy split-tunnel TLS handshake, agent CLI availability, selected Stage 5 posture (`6867` Orca privacy/isolation/zero-wildcard/`0755` AppImage/`libfuse.so.2`/`local-only` checks, `6768` Paseo `0600`/`bcrypt`/zero-wildcard checks, or `none`), and Ansible syntax.
2. **Artifact & Leak Judge (for skill maintainers):** `python3 scripts/verify_no_leaks.py` and `bash scripts/verify_bootstrap_artifacts.sh` ensuring zero leaked host PII/keys and 100% syntax validity across all bundled scripts and templates.

## Progressive Disclosure References

- Read [references/BOOTSTRAP_DAG.md](references/BOOTSTRAP_DAG.md) when planning or resuming stages across Linux, Windows, or WSL2.
- Read [references/WORKSPACE_CONTRACT.md](references/WORKSPACE_CONTRACT.md) when establishing workspace directories, `.worktrees` pools, or green-field project skeletons.
- Read [references/TROUBLESHOOTING.md](references/TROUBLESHOOTING.md) only when a stage probe returns a specific failure code.
