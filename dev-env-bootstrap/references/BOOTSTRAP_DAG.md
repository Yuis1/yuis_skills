[English](BOOTSTRAP_DAG.md) | [简体中文](BOOTSTRAP_DAG.zh-CN.md)

# Bootstrap Dependency Graph and Stage Invariants

Initializing a multi-agent workstation fails when tools are installed in arbitrary order. Follow this strict causal dependency graph (`Stage 0 → Stage 6`) so every stage builds on verified prerequisites.

```mermaid
flowchart TD
    S0["Stage 0: OS Shell & Safety Guardrails (pwsh / Git Bash / WSL2 / trash-cli / dcg)"] --> S1A["Stage 1A: Domestic Package Mirrors (apt/winget, npm, pip/uv, cargo, Go, Docker, Flutter)"]
    S1A --> S1B["Stage 1B: Split-Tunnel Proxy (ShellCrash / v2rayA / v2rayN)"]
    S1B --> S2["Stage 2: Workspace Topology & Local Ansible IaC Skeleton (.worktrees, ops/, .local-secrets/)"]
    S1A --> S3["Stage 3: Core Runtimes & Coding Agent CLIs (Node, uv, Codex, Claude, Pi, Agy, OpenCode+Browse, CodeBuddy)"]
    S1B --> S3
    S2 --> S3
    S3 --> S4["Stage 4: Mobile Connectivity Mode (Path A: Tailscale tailscale0 IP / Path B: Official Relay)"]
    S3 --> S5["Stage 5: Paseo Daemon Service, Password Auth & Mobile Pairing"]
    S4 --> S5
    S5 --> S6["Stage 6: Ansible IaC Convergence, End-to-End Doctor Judge & Self-Ejection"]
```

## Why Dependency Order Is Non-Negotiable

1. **Stage 0 before Stage 1–6 (Shell & Filesystem Integrity):**
   - On Windows, legacy Windows PowerShell 5.1 defaults to UTF-16LE/GBK encodings and lacks modern cross-platform pipeline behavior, while default Git settings corrupt shell scripts via `CRLF` conversion (`core.autocrlf=true`) and fail on deep monorepo paths (`core.longpaths=false`). Upgrading to **PowerShell 7 (`pwsh`)** and **Git for Windows (`Git Bash`)** first eliminates encoding and path failures across all downstream stages.
   - On Linux, deploying `trash-cli` and Destructive Command Guard (`dcg`) first guarantees that any config rotation or old-binary retirement during bootstrap is recoverable.
2. **Stage 1A (Domestic Mirrors) before Stage 1B (Proxy) and Stage 3 (Runtimes):**
   - On a fresh machine in mainland China, neither the proxy client nor language runtimes (`Node.js`, `uv`, `Ansible`, `Docker`) are installed yet. Configuring domestic package mirrors first allows `apt`, `winget`, `npm`, `pip`/`uv`, and `Docker` to pull base packages at full domestic bandwidth immediately—even before the proxy is running.
   - Once **Stage 1B (Split-Tunnel Proxy)** is active, domestic mirrors continue routing directly (`DIRECT`) while overseas AI endpoints (`api.openai.com`, `api.anthropic.com`, `generativelanguage.googleapis.com`, `github.com`) route through the proxy tunnel.
3. **Stage 2 (Workspace & `.local-secrets/`) before Stage 3–5 (Credentials & IaC):**
   - Coding Agents, proxy subscriptions, Tailscale keys, and Paseo daemon auth all require persistent secrets and shared `AGENTS.md` instructions. Creating `<WORKSPACE_ROOT>/ops/.local-secrets/` (`0700`) and cloning `<WORKSPACE_ROOT>/skills` first provides a single authoritative vault and instruction source instead of scattering credentials in temporary files.
4. **Stage 3 (Coding Agent CLIs on `PATH`) before Stage 5 (Paseo Daemon Startup):**
   - When `paseo` daemon starts, it inspects its startup `PATH` (`~/.local/bin`, `/usr/local/bin`) to discover available agent providers (`codex`, `claude`, `pi`, `antigravity`, `opencode`, `codebuddy-code`).
   - If Paseo is started before Coding Agent CLIs are installed, or if a user installs an agent into an unexported package-manager directory without restarting Paseo, the provider remains `unavailable` inside Paseo.
5. **Stage 4 (`tailscale0` IPv4 Ready) before Stage 5 (Paseo Listener Binding):**
   - To enforce the zero-LAN-exposure security boundary, Paseo binds only to `127.0.0.1` and (when Path A is selected) the host's exact `tailscale0` IPv4 address (`100.x.y.z`).
   - If Paseo attempts to bind to a Tailscale IP before `tailscaled` is authenticated and `tailscale0` is up, the daemon either fails `EADDRNOTAVAIL` or tempts users to fall back to `0.0.0.0` (which is strictly forbidden).

## Stage Checkpoint Contract

Every stage records its completion receipt in `<WORKSPACE_ROOT>/ops/.local-secrets/.bootstrap-state.json` (`0600`) only after its live probe succeeds:

| Stage ID | Required Prerequisite | Live Probe Command | Pass Criteria |
| --- | --- | --- | --- |
| `STAGE_0_OS` | None | `env_doctor_probe --stage 0` | `git`, `python3`/`pwsh` ready; `core.autocrlf=false`; `trash-put` available on Linux |
| `STAGE_1A_MIRRORS` | `STAGE_0_OS` | `env_doctor_probe --stage 1a` | `~/.npmrc` and `pip.conf` configured; domestic registry HEAD/meta query < 3s |
| `STAGE_1B_PROXY` | `STAGE_1A_MIRRORS` | `env_doctor_probe --stage 1b` | Overseas AI/GitHub TLS handshake succeeds via proxy; domestic mirror stays direct |
| `STAGE_2_WORKSPACE` | `STAGE_1B_PROXY` | `env_doctor_probe --stage 2` | `<WORKSPACE_ROOT>`, `.worktrees`, `ops/`, and `.local-secrets/` (`0700`) exist |
| `STAGE_3_AGENTS` | `STAGE_1A_MIRRORS`, `STAGE_1B_PROXY`, `STAGE_2_WORKSPACE` | `env_doctor_probe --stage 3` | Selected Agent CLIs resolve in `~/.local/bin`; shared `AGENTS.md` & skills linked |
| `STAGE_4_NETWORK` | `STAGE_3_AGENTS` | `env_doctor_probe --stage 4` | Path A: `tailscale status` online with `100.x.y.z`; Path B: `RELAY_MODE=official` |
| `STAGE_5_PASEO` | `STAGE_3_AGENTS`, `STAGE_4_NETWORK` | `env_doctor_probe --stage 5` | `paseo` daemon active; zero `0.0.0.0` listen; password auth enforced; providers listed |
| `STAGE_6_IAC` | `STAGE_5_PASEO` | `env_doctor_probe --stage 6` | `ansible-playbook --syntax-check` passes; full doctor report green; skill self-ejected |
