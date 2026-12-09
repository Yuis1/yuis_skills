[English](TROUBLESHOOTING.md) | [简体中文](TROUBLESHOOTING.zh-CN.md)

# Bootstrap Fault-Tree Troubleshooting

Read only the section matching the error code emitted by `scripts/env_doctor_probe.sh` or `scripts/bootstrap-wizard.sh`.

## `ERR_WIN_SHELL_LEGACY` — Windows PowerShell 5.1 or Missing Git Bash

- **Symptom:** scripts fail with encoding corruption, missing `bash`, or `Filename too long` on Windows.
- **Recovery:**
  1. Install PowerShell 7 and Git for Windows via `winget`:
     ```powershell
     winget install --id Microsoft.PowerShell --source winget
     winget install --id Git.Git --source winget
     ```
  2. Restart the terminal using `pwsh` and apply Git filesystem invariants:
     ```powershell
     git config --global core.autocrlf false
     git config --global core.longpaths true
     git config --global i18n.commitEncoding utf-8
     git config --global i18n.logOutputEncoding utf-8
     ```

## `ERR_PROXY_SPLIT_FAILED` — Overseas AI Endpoints Unreachable or Domestic Mirrors Routed Through Proxy

- **Symptom:** `STAGE_1B_PROXY` fails because overseas endpoints (`api.openai.com`, `github.com`) time out, or domestic mirrors (`npmmirror.com`, `tsinghua.edu.cn`) are routed through an overseas proxy node.
- **Recovery:**
  - **Linux (`ShellCrash` / `v2rayA`):** verify TUN or TProxy split-routing mode is set to bypass mainland China IPs/domains (`CN Direct / Rule Mode`), and confirm local HTTP/SOCKS ports (`7890` / `20171`) are listening on `127.0.0.1`. Add internal private Git domains (such as `git.internal.example`) to `NO_PROXY`.
  - **Windows + WSL2 (`v2rayN`):** enable **"Allow LAN connections"** in v2rayN when using WSL2 NAT mode, or enable WSL2 `networkingMode=mirrored` in `%USERPROFILE%\.wslconfig` so WSL2 shares `127.0.0.1:<proxy_port>` directly with the Windows host.

## `ERR_ORCA_UNSAFE_BIND` — Orca Exposed on `0.0.0.0`/`::` or Missing Privacy / Hardening Flags

- **Symptom:** `STAGE_5_CONTROL_PLANE` fails with `ERR_ORCA_UNSAFE_BIND`.
- **Root Cause:** `orca-server` is listening on `0.0.0.0` or `::` on port `6867`, `orca-server.service` lacks `--refuse-public` or `ORCA_USER_DATA_PATH=`, or `ORCA_TELEMETRY_DISABLED=1` / `DO_NOT_TRACK=1` is not configured.
- **Recovery:**
  1. Ensure `~/.config/environment.d/90-orca-privacy.conf` (or Windows User env) sets `ORCA_TELEMETRY_DISABLED=1` and `DO_NOT_TRACK=1`.
  2. Update `~/.config/systemd/user/orca-server.service` so `ExecStart` sets `--supervise --no-pairing --bind <127.0.0.1 or TAILSCALE_IPV4> --pairing-address <same> --port 6867 --refuse-public` with `ORCA_USER_DATA_PATH=~/.local/share/orca-server`.
  3. Reload and restart: `systemctl --user daemon-reload && systemctl --user restart orca-server.service`.

## `ERR_ORCA_NOT_INSTALLED` — Orca Selected in Stage 5 but Launcher / Server Binary Missing

- **Symptom:** `STAGE_5_CONTROL_PLANE` fails with `ERR_ORCA_NOT_INSTALLED` while `CONTROL_PLANE_CHOICE` resolves to `orca` or `both`.
- **Recovery:**
  - If you want **Orca**, install the official Desktop package (`orca-linux.AppImage` to `~/.local/opt/orca/orca-linux.AppImage` mode `0755` for zero-`sudo` auto-updates, `Orca.app` on macOS, or Windows installer) and/or extract the standalone `orca-server` archive linked at `~/.local/bin/orca-server-cli` from [Orca Releases](https://github.com/stablyai/orca/releases); optional official Orca sign-in is allowed while telemetry stays disabled via `ORCA_TELEMETRY_DISABLED=1` and `DO_NOT_TRACK=1`.
  - If you intentionally want **Paseo only** or **CLI-only**, set `ops_control_plane_choice: "paseo"` or `ops_control_plane_choice: "none"` in `<WORKSPACE_ROOT>/ops/host_vars/local-workstation.yml`.

## `ERR_ORCA_LOCK_CONFLICT` — Orca Desktop and Headless Server Contend for `orcad.lock`

- **Symptom:** closing Orca Desktop terminates active background agent sessions, or starting headless `orca-server` fails claiming another daemon lock in `~/.config/orca`.
- **Recovery:**
  1. Isolate headless state strictly into `ORCA_USER_DATA_PATH=~/.local/share/orca-server` (`0700`) while leaving Desktop on `~/.config/orca`.
  2. Set `KillMode=process` and `ORCA_USER_DATA_PATH` inside `orca-server.service`, enable lingering via `loginctl enable-linger`, and restart `orca-server.service`.

## `ERR_ORCA_BINARY_COLLISION` — Linux `/usr/bin/orca` Invokes GNOME Screen Reader

- **Symptom:** running `orca --version` or launching `orca` on Linux starts the GNOME accessibility screen reader instead of Orca IDE/Server.
- **Recovery:**
  - **Never** overwrite `/usr/bin/orca`. Invoke Orca Desktop via `~/.local/bin/orca-desktop-launch` (`orca-linux.AppImage` / `orca-ide`) and headless server commands via `~/.local/bin/orca-server-cli`. On headless-only hosts without desktop accessibility, expose `/usr/local/bin/orca-ide` only if needed as a wrapper to `orca-server-cli`.

## `ERR_ORCA_AUTO_UPDATE_OR_RELAY` — AppImage Auto-Update Blocked, Agent Proxy Missing, or Relay Selected

- **Symptom:** Orca prompts for manual `sudo apt` updates (`orca-linux.AppImage` absent or not writable), update checks or Coding Agents (`antigravity` / `agy acp`, `codex`, `claude`) time out in Desktop or remote `orca-server`, or multi-device pairing routes through `Orca Relay` instead of `Tailscale`.
- **Root Cause:** Desktop was installed as root-owned `.deb`, `libfuse.so.2`, `libsecret-tools` (`secret-tool`), or `/etc/apparmor.d/orca-appimage` is missing, `orca-server.service` / Desktop launch lacks `http_proxy` / `https_proxy` / `NO_PROXY` / `NODE_USE_ENV_PROXY=1`, or `profile-state.db` retains `mobilePairingConnectionMode` = `automatic`.
- **Exact Fix:**
  1. Place the official AppImage at user-writable `~/.local/opt/orca/orca-linux.AppImage` (`0755`), install `libfuse2t64` (or `libfuse2`) and `libsecret-tools`, add `/etc/apparmor.d/orca-appimage` when `apparmor_restrict_unprivileged_userns=1`, and set `ORCA_SERVE_APPIMAGE` in `orca-server.service`.
  2. Inject fail-open proxy checking (`~/.local/bin/orca-desktop-launch`) and `http_proxy` / `https_proxy` / `NO_PROXY` (`100.64.0.0/10`, `.ts.net`, internal Git domains such as `git.internal.example`) + `NODE_USE_ENV_PROXY=1` into both Desktop and `orca-server.service` so `agy acp` and update checks work.
  3. Clear local Desktop repos/setups (`project setup-delete` / `project remove` under a temporary loopback `orca-ide serve`, waiting `3s` debounce to flush), close Orca (confirm `orcad.lock` is gone), and run `orca-set-mobile-connection-mode.py` with `--mode local-only` (keeping custom address `null`, preferring `100.x.y.z` over `Orca Relay`) and `--default-environment-name <host>` (pinning `activeRuntimeEnvironmentId`).
  4. On `--no-pairing` servers, first bootstrap any uninitialized headless Linux desktop once under `xvfb-run -a` preserving `DBUS_SESSION_BUS_ADDRESS` and `XDG_RUNTIME_DIR` (`~/.config/orca`), mint live offers with `orca-server-cli pair --address <TAILSCALE_IPV4> --rotate --json`, register via `ORCA_USER_DATA_PATH="$HOME/.config/orca" orca-server-cli environment add --name <host> --pairing-code <url> --json`, and verify with `--environment <host> status --json`.

## `ERR_ORCA_THIN_CLIENT_OR_AGENT_ADOPT` — Antigravity Keyring Failure, Fence-1 Import Collision, or Dual-Environment Drift

- **Symptom:** Antigravity (`agy`) reports account/keyring errors inside Orca (`accounts.antigravityReadCurrent` / `accounts.antigravityList`), external chat adoption fails with Fence-1 `agent_session_provider_handle_invalid`, `codebuddy` import returns `structured_agent_session_unsupported` (`hostUnsupported`), Desktop defaults back to `Local Linux` (`~/.config/orca`) instead of the host's `orca-server`, or mobile shows duplicate nested host trees when opening one host while Desktop listens on `0.0.0.0:6768`.
- **Root Cause:** Linux host lacks `libsecret-tools` (`secret-tool`), calling `agentSession.create` over the Unix socket omits `clientCapabilities` (triggering immediate Fence-1 launch instead of `atRest` adoption), the provider declares `transcriptImport: null` (`codebuddy`), `activeRuntimeEnvironmentId` was not pinned to the paired local `orca-server`, or mobile was paired to Desktop (`~/.config/orca`) — triggering `pairingReach == "network"` listener widening (`0.0.0.0:6768`) plus `mobile.desktop-relay.v1` / `pairing.delegatedMobileDevice.sync` (`parentDeviceId`) relay fan-out (and Desktop-promoted devices keep `forkedFrom`, causing `revokeDevicesNow` cascade revocation when Desktop devices are cleared).
- **Recovery:**
  1. Install `libsecret-tools` on every Linux Desktop and `orca-server` host, and confirm `command -v secret-tool` succeeds.
  2. When adopting external agent histories, connect over the E2EE WebSocket declaring `clientCapabilities` (including `agentSession.create.message.v1`) in `e2ee_auth` so sessions adopt `atRest` (`runtimeFence == 1`) without provider handle collisions; skip providers advertising `transcriptImport: null` (`codebuddy`) rather than bypassing upstream checks.
  3. Keep Desktop (`~/.config/orca`) at `0` local repos and `0` local chats, pair the local `orca-server` over Tailscale (`100.x.y.z:6867`), and configure `orca_desktop_default_runtime_environment_name` (`--default-environment-name`) so Desktop defaults to `orca-server` even though `Local Linux` remains visible in the UI.
  4. If mobile paired to Desktop (`0.0.0.0:6768` / nested hosts), delete the Desktop entries on mobile, clear active `pairingReach == "network"` devices from Desktop `~/.config/orca/orca-devices.json`, restart Desktop to shrink back to `127.0.0.1`, and re-pair mobile directly to each `orca-server` using `orca-server-cli pair --mobile --address <TAILSCALE_IPV4>` (never via `pairing.delegatedMobileDevice.createOffer`).

## `ERR_PASEO_PROVIDER_MISSING` — Installed Coding Agent Unavailable (Applies When Paseo Is Enabled)

- **Symptom:** an Agent CLI works in an interactive terminal (`codex --version` or `opencode --version`), but `paseo` (or `STAGE_3_AGENTS`) reports no providers or `unavailable` when `paseo` or `both` is enabled.
- **Root Cause:** `paseo` daemon started before `~/.local/bin` or the user's npm/pnpm bin directory was present in the service environment `PATH`, or duplicate stale binaries exist on `PATH`.
- **Recovery:**
  1. Check all visible binaries with `which -a codex claude pi agy opencode codebuddy`.
  2. Remove duplicate shims outside `~/.local/bin` using `trash-put`.
  3. Reload and restart the Paseo daemon (`systemctl --user restart paseo` or `sudo systemctl restart paseo`), then verify with `paseo ls` or `env_doctor_probe --stage 5`.

## `ERR_PASEO_UNSAFE_BIND` — Paseo Listening on `0.0.0.0` or `::` (Applies When Paseo Is Enabled)

- **Symptom:** `STAGE_5_CONTROL_PLANE` fails with `ERR_PASEO_UNSAFE_BIND` while Paseo is enabled (`paseo` or `both`).
- **Root Cause:** `~/.paseo/config.json` has `daemon.listen` set to `0.0.0.0` or an unauthenticated LAN address, or lacks a valid `bcrypt` password hash.
- **Recovery:**
  - Under **Path A (Tailscale)**: query the exact `tailscale0` IPv4 via `tailscale ip -4`, set string `daemon.listen` strictly to `"<TAILSCALE_IPV4>:6768"`, and set a bcrypt hash in `daemon.auth.password` via `paseo daemon set-password`.
  - Under **Path B (Official Relay)**: set string `daemon.listen` strictly to `"127.0.0.1:6768"`, enable `daemon.relay.enabled = true`, set a bcrypt hash in `daemon.auth.password` via `paseo daemon set-password`, and run `paseo pair --relay`.

## `ERR_TAILSCALE_RELAY_ONLY` — Mobile Phone Stuck on High-Latency DERP Relay

- **Symptom:** `tailscale ping <mobile-peer>` never upgrades from `via DERP(...)` to a direct UDP peer address.
- **Recovery:**
  1. Pin a static UDP port (`tailscale_client_port`, e.g., `41641/udp`) in `/etc/default/tailscaled` and allow that UDP port on the host firewall and router port-forwarding table.
  2. Disable router Symmetric NAT or SIP ALG if configurable.
  3. If the mobile carrier enforces strict UDP blocking and you only need local single-host access, set `orca_bind_mode: "loopback"`, or keep Tailscale DERP / switch mobile Paseo to **Path B (Paseo Official Relay)** with password authentication enabled.

## `ERR_BROWSE_EXTENSION_DISCONNECTED` — OpenCode `browse` Relay Not Connected to Browser

- **Symptom:** `browse status` reports the extension is offline or port `19988` is unreachable.
- **Recovery:**
  1. Verify `~/.local/bin/browse --version` is `0.1.0` or newer.
  2. In a desktop graphical terminal, run `~/.local/bin/browse install` (or `browse pair`) and confirm the **OpenCode Browse** extension is enabled in Chrome or Edge.
  3. Run `browse status` to confirm the extension WebSocket handshake succeeded.
