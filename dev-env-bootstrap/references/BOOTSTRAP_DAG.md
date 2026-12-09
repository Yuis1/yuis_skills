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
    S3 --> S4["Stage 4: Overlay Network & Access Mode (Tailscale 100.x.y.z / Loopback / Paseo Relay)"]
    S3 --> S5["Stage 5: Optional Control Plane (Orca [Recommended] / Paseo / Both / None)"]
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
   - Coding Agents, proxy subscriptions, Tailscale keys, and optional Paseo auth all require persistent secrets and shared `AGENTS.md` instructions. Creating `<WORKSPACE_ROOT>/ops/.local-secrets/` (`0700`) and cloning `<WORKSPACE_ROOT>/skills` first provides a single authoritative vault and instruction source instead of scattering credentials in temporary files.
4. **Stage 3 (Coding Agent CLIs on `PATH`) before Stage 5 (Orca / Paseo Control Plane Startup):**
   - When Orca or the `paseo` daemon starts, it inspects `PATH` (`~/.local/bin`, `/usr/local/bin`) to resolve installed Coding Agent CLIs (`codex`, `claude`, `pi`, `antigravity`, `opencode`, `codebuddy-code`).
   - Installing agent binaries into `~/.local/bin` before configuring Stage 5 prevents missing-provider errors (`unavailable` in Paseo or empty agent runners in Orca).
5. **Stage 4 (Overlay Network & Process/Data Isolation) before Stage 5 (Orca / Paseo Listener Binding):**
   - Both Orca and Paseo bind strictly to `127.0.0.1` or the host's validated `tailscale0` IPv4 (`100.x.y.z`); never start a remote listener before `tailscale0` is up, or services either fail `EADDRNOTAVAIL` or risk an unsafe `0.0.0.0` bind. Enforce `--refuse-public --no-pairing` on Orca and `bcrypt` password auth on Paseo (`--no-pairing` only suppresses startup offers; live Tailscale desktops still pair dynamically via `orca-server-cli pair --address <TAILSCALE_IPV4> --rotate --json`).
   - On Linux, Orca avoids colliding with `/usr/bin/orca` (GNOME screen reader) by keeping Desktop as `orca-linux.AppImage`/`orca-ide` (`~/.local/opt/orca/orca-linux.AppImage` wrapped by fail-open `~/.local/bin/orca-desktop-launch` for zero-`sudo` auto-updates) and headless server under `~/.local/bin/orca-server-cli` (with `ORCA_SERVE_APPIMAGE`), requires `libsecret-tools` (`secret-tool`) for Linux Antigravity keyring lookups (`accounts.antigravityReadCurrent` / `accounts.antigravityList`), isolates authoritative state under `ORCA_USER_DATA_PATH=~/.local/share/orca-server` (`--external-worktree-visibility show`) from thin-client Desktop `~/.config/orca` (`KillMode=process`, preventing `orcad.lock` races and desktop-close kills), keeps Desktop at `0` local repos/chats (waiting `3s` debounce after `project setup-delete` / `project remove`), injects proxy env + `NODE_USE_ENV_PROXY=1` + `NO_PROXY` (`100.64.0.0/10`, `.ts.net`, internal Git domains) into both Desktop and `orca-server.service`, enforces `ORCA_TELEMETRY_DISABLED=1` and `DO_NOT_TRACK=1` while allowing optional official Orca sign-in, pairs local (`<TAILSCALE_IPV4>:6867`) and peer `orca-server` hosts, converges `mobilePairingConnectionMode` to `local-only` (`mobilePairingCustomAddress` `null`, prioritizing Tailscale over Orca Relay) and pins `activeRuntimeEnvironmentId` via `orca_desktop_default_runtime_environment_name` (`--default-environment-name`) since `Local Linux` cannot be hidden in Desktop UI. Pair mobile directly via `orca-server-cli pair --mobile --address <TAILSCALE_IPV4>` to each headless `orca-server` (never to Desktop `~/.config/orca` or via `pairing.delegatedMobileDevice.createOffer`), keeping `0` active `pairingReach == "network"` devices on Desktop (preventing `0.0.0.0:6768` listener widening, `mobile.desktop-relay.v1` + `pairing.delegatedMobileDevice.sync` `parentDeviceId` host nesting, and `forkedFrom` cascade revocation under `revokeDevicesNow`). External chat migrations must connect over E2EE WebSocket declaring `clientCapabilities` (including `agentSession.create.message.v1`) in `e2ee_auth` to adopt sessions `atRest` (`runtimeFence == 1`) without Fence-1 `agent_session_provider_handle_invalid` collisions, skipping `transcriptImport: null` providers (`codebuddy`).

## Stage Checkpoint Contract

Every stage records its completion receipt in `<WORKSPACE_ROOT>/ops/.local-secrets/.bootstrap-state.json` (`0600`) only after its live probe succeeds:

| Stage ID | Required Prerequisite | Live Probe Command | Pass Criteria |
| --- | --- | --- | --- |
| `STAGE_0_OS` | None | `env_doctor_probe --stage 0` | `git`, `python3`/`pwsh` ready; `core.autocrlf=false`; `trash-put` available on Linux |
| `STAGE_1A_MIRRORS` | `STAGE_0_OS` | `env_doctor_probe --stage 1a` | `~/.npmrc` and `pip.conf` configured; domestic registry HEAD/meta query < 3s |
| `STAGE_1B_PROXY` | `STAGE_1A_MIRRORS` | `env_doctor_probe --stage 1b` | Overseas AI/GitHub TLS handshake succeeds via proxy; domestic mirror stays direct |
| `STAGE_2_WORKSPACE` | `STAGE_1B_PROXY` | `env_doctor_probe --stage 2` | `<WORKSPACE_ROOT>`, `.worktrees`, `ops/`, and `.local-secrets/` (`0700`) exist |
| `STAGE_3_AGENTS` | `STAGE_1A_MIRRORS`, `STAGE_1B_PROXY`, `STAGE_2_WORKSPACE` | `env_doctor_probe --stage 3` | Selected Agent CLIs resolve in `~/.local/bin`; shared `AGENTS.md` & skills linked |
| `STAGE_4_NETWORK` | `STAGE_3_AGENTS` | `env_doctor_probe --stage 4` | Tailscale online with `100.x.y.z`, local-only `loopback`, `RELAY_MODE=official`, or `none` |
| `STAGE_5_CONTROL_PLANE` | `STAGE_3_AGENTS`, `STAGE_4_NETWORK` | `env_doctor_probe --stage 5` | Selected control plane healthy: Orca (telemetry off, `--refuse-public`, isolated `ORCA_USER_DATA_PATH`, zero `0.0.0.0` on `6867`, `0755` AppImage + `libfuse.so.2`, `local-only` Tailscale default), optional Paseo (`0600` config, `bcrypt` auth, zero `0.0.0.0` on `6768`), `both`, or `none` |
| `STAGE_6_IAC` | `STAGE_5_CONTROL_PLANE` | `env_doctor_probe --stage 6` | `ansible-playbook --syntax-check` passes; full doctor report green; skill self-ejected |
