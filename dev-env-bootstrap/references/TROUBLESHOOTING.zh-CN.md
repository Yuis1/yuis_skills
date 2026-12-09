[English](TROUBLESHOOTING.md) | [简体中文](TROUBLESHOOTING.zh-CN.md)

# 自举故障树排障指南

仅当 `scripts/env_doctor_probe.sh` 或 `scripts/bootstrap-wizard.sh` 返回具体错误码时，按对应章节排查。

## `ERR_WIN_SHELL_LEGACY` — Windows PowerShell 5.1 版本过旧或缺失 Git Bash

- **故障现象：** 在 Windows 下运行脚本出现编码乱码、找不到 `bash` 或报 `Filename too long`。
- **恢复步骤：**
  1. 通过 `winget` 安装最新版 PowerShell 7 与 Git for Windows：
     ```powershell
     winget install --id Microsoft.PowerShell --source winget
     winget install --id Git.Git --source winget
     ```
  2. 使用 `pwsh` 重新打开终端，并写入 Git 文件系统安全不变量：
     ```powershell
     git config --global core.autocrlf false
     git config --global core.longpaths true
     git config --global i18n.commitEncoding utf-8
     git config --global i18n.logOutputEncoding utf-8
     ```

## `ERR_PROXY_SPLIT_FAILED` — 海外 AI 接口不可达或国内镜像被代理绕行

- **故障现象：** `STAGE_1B_PROXY` 失败，表现为海外端点（`api.openai.com`、`github.com`）连接超时，或国内镜像源（`npmmirror.com`、`tsinghua.edu.cn`）被错误发往海外代理节点。
- **恢复步骤：**
  - **Linux（`ShellCrash` / `v2rayA`）：** 确认 TUN 或 TProxy 分流模式已设置为绕过中国大陆域名与 IP（`CN Direct / Rule Mode`，即绕过中国大陆规则分流模式），并确认本地 HTTP/SOCKS 端口（`7890` / `20171`）已在 `127.0.0.1` 监听；同时将私有或内部 Git 域名（如 `git.internal.example`）写入 `NO_PROXY`。
  - **Windows + WSL2（`v2rayN`）：** 若使用 WSL2 NAT 模式，需在 v2rayN 中勾选**“允许来自局域网的连接”**；或推荐在 `%USERPROFILE%\.wslconfig` 中开启 `networkingMode=mirrored` 镜像网络模式，使 WSL2 与 Windows 宿主机直接共享 `127.0.0.1:<proxy_port>`。

## `ERR_ORCA_UNSAFE_BIND` — Orca 暴露在 `0.0.0.0`/`::` 或缺少隐私与安全参数

- **故障现象：** `STAGE_5_CONTROL_PLANE` 报 `ERR_ORCA_UNSAFE_BIND` 失败。
- **根本原因：** `orca-server` 监听在 `0.0.0.0` 或 `::` 的 `6867` 端口、`orca-server.service` 缺少 `--refuse-public` 或 `ORCA_USER_DATA_PATH=`，或未配置 `ORCA_TELEMETRY_DISABLED=1` / `DO_NOT_TRACK=1`。
- **恢复步骤：**
  1. 确保 `~/.config/environment.d/90-orca-privacy.conf`（或 Windows 用户环境变量）写入 `ORCA_TELEMETRY_DISABLED=1` 与 `DO_NOT_TRACK=1`。
  2. 更新 `~/.config/systemd/user/orca-server.service`，确保 `ExecStart` 使用 `--supervise --no-pairing --bind <127.0.0.1 or TAILSCALE_IPV4> --pairing-address <same> --port 6867 --refuse-public` 并设置 `ORCA_USER_DATA_PATH=~/.local/share/orca-server`。
  3. 重载并重启服务：`systemctl --user daemon-reload && systemctl --user restart orca-server.service`。

## `ERR_ORCA_NOT_INSTALLED` — 已选择 Orca 但缺少桌面端或无头服务端

- **故障现象：** `CONTROL_PLANE_CHOICE` 解析为 `orca` 或 `both`，但 `STAGE_5_CONTROL_PLANE` 报 `ERR_ORCA_NOT_INSTALLED`。
- **恢复步骤：**
  - 若希望使用 **Orca**，请从 [Orca Releases](https://github.com/stablyai/orca/releases) 安装官方桌面包（Linux 优先下载 `orca-linux.AppImage` 至 `~/.local/opt/orca/orca-linux.AppImage` 并设 `0755` 以实现免 `sudo` 自动更新，macOS 为 `Orca.app`，Windows 用安装包）与/或解压独立无头 `orca-server` 压缩包并链接至 `~/.local/bin/orca-server-cli`；允许按需登录官方 Orca 账号，同时保持 `ORCA_TELEMETRY_DISABLED=1` 与 `DO_NOT_TRACK=1` 关闭遥测。
  - 若确实仅需 **Paseo** 或 **纯 CLI 工作站**，请在 `<WORKSPACE_ROOT>/ops/host_vars/local-workstation.yml` 中设置 `ops_control_plane_choice: "paseo"` 或 `ops_control_plane_choice: "none"`。

## `ERR_ORCA_LOCK_CONFLICT` — Orca 桌面端与无头服务端争抢 `orcad.lock`

- **故障现象：** 关闭 Orca 桌面端导致后台运行中的 Agent 会话同时终止，或启动无头 `orca-server` 时提示 `~/.config/orca` 存在锁文件冲突。
- **恢复步骤：**
  1. 将无头服务端数据目录严格隔离至 `ORCA_USER_DATA_PATH=~/.local/share/orca-server`（`0700`），桌面端继续独立使用 `~/.config/orca`。
  2. 在 `orca-server.service` 中同时配置 `KillMode=process` 与 `ORCA_USER_DATA_PATH`，执行 `loginctl enable-linger` 并重启 `orca-server.service`。

## `ERR_ORCA_BINARY_COLLISION` — Linux 下 `/usr/bin/orca` 误触 GNOME 屏幕阅读器

- **故障现象：** 在 Linux 终端执行 `orca --version` 或 `orca` 时启动的是 GNOME 无障碍屏幕阅读器而非 Orca IDE/Server。
- **恢复步骤：**
  - **严禁**替换或覆盖 `/usr/bin/orca`。桌面端通过 `~/.local/bin/orca-desktop-launch`（`orca-linux.AppImage` / `orca-ide`）启动，无头服务端统一通过 `~/.local/bin/orca-server-cli` 调用；无桌面无障碍需求的纯无头主机如确需兼容命令，仅可谨慎提供指向 `orca-server-cli` 的 `/usr/local/bin/orca-ide`。

## `ERR_ORCA_AUTO_UPDATE_OR_RELAY` — AppImage 自动更新受阻、无头端缺少代理或默认走中继

- **故障现象：** Orca 每次更新提示手工 `sudo apt`（未部署用户可写的 `orca-linux.AppImage`）、桌面端或远端 `orca-server` 检查更新与 Coding Agents（`antigravity` / `agy acp`、`codex`、`claude`）超时，或多端连接默认走 `Orca Relay` 而非 `Tailscale`。
- **根本原因：** 桌面端仍使用 root 属主的 `.deb`、缺少 `libfuse.so.2`、`libsecret-tools`（`secret-tool`）或 `/etc/apparmor.d/orca-appimage`、`orca-server.service` 或桌面端未注入 `http_proxy` / `https_proxy` / `NO_PROXY` / `NODE_USE_ENV_PROXY=1`，或 `profile-state.db` 中的 `mobilePairingConnectionMode` 仍为 `automatic`。
- **精确修复：**
  1. 将官方 AppImage 部署至用户可写路径 `~/.local/opt/orca/orca-linux.AppImage`（`0755`），安装 `libfuse2t64`（或 `libfuse2`）与 `libsecret-tools`，当 `apparmor_restrict_unprivileged_userns=1` 时配置 `/etc/apparmor.d/orca-appimage`，并在 `orca-server.service` 中设置 `ORCA_SERVE_APPIMAGE`。
  2. 为桌面端（`~/.local/bin/orca-desktop-launch` 探测代理连通后 fail-open 注入）与 `orca-server.service` 注入 `http_proxy` / `https_proxy` / `NO_PROXY`（包含 `100.64.0.0/10`、`.ts.net` 与内部 Git 域名如 `git.internal.example`）以及 `NODE_USE_ENV_PROXY=1`，确保 `agy acp` 与自动更新恢复。
  3. 清理本地桌面仓库与本地配置（在临时回环 `orca-ide serve` 下执行 `project setup-delete` / `project remove` 并等待 `3s` 防抖落盘），退出 Orca（确认 `orcad.lock` 已清除）后运行 `orca-set-mobile-connection-mode.py` 传入 `--mode local-only`（自定义地址保持 `null`，使客户端优先使用 `100.x.y.z` 而非 `Orca Relay`）与 `--default-environment-name <host>`（固定 `activeRuntimeEnvironmentId`）。
  4. 对于启用 `--no-pairing` 的服务端，未图形首登的无头 Linux 桌面端需先保留 `DBUS_SESSION_BUS_ADDRESS` 与 `XDG_RUNTIME_DIR` 在 `xvfb-run -a` 下初始化一次 `~/.config/orca`，再于服务端执行 `orca-server-cli pair --address <TAILSCALE_IPV4> --rotate --json` 签发动态配对码，于桌面端执行 `ORCA_USER_DATA_PATH="$HOME/.config/orca" orca-server-cli environment add --name <host> --pairing-code <url> --json` 添加并用 `--environment <host> status --json` 验收。

## `ERR_ORCA_THIN_CLIENT_OR_AGENT_ADOPT` — Antigravity 密钥环失败、Fence-1 导入冲突或双环境漂移

- **故障现象：** Antigravity（`agy`）在 Orca 内报账号与密钥环错误（`accounts.antigravityReadCurrent` / `accounts.antigravityList`）、导入历史对话触发 Fence-1 `agent_session_provider_handle_invalid`、`codebuddy` 历史导入返回 `structured_agent_session_unsupported`（`hostUnsupported`）、桌面端默认回到 `Local Linux`（`~/.config/orca`）而非本机 `orca-server`，或手机进入单一桌面主机后出现重复嵌套的多机项目视图且桌面端监听在 `0.0.0.0:6768`。
- **根本原因：** Linux 主机缺少 `libsecret-tools`（`secret-tool`），经由 Unix Socket 调用 `agentSession.create` 时缺少 `clientCapabilities`（导致直接触发 Fence-1 启动而非 `atRest` 纳管），提供方声明 `transcriptImport: null`（`codebuddy`），未将 `activeRuntimeEnvironmentId` 固定到本机已配对 `orca-server`，或手机错误配对至桌面端（`~/.config/orca`）——触发 `pairingReach == "network"` 放宽监听至 `0.0.0.0:6768` 及 `mobile.desktop-relay.v1` / `pairing.delegatedMobileDevice.sync`（`parentDeviceId`）中继广播（且经桌面端提权的移动设备仍带有 `forkedFrom`，在清理桌面端设备时会被 `revokeDevicesNow` 级联吊销）。
- **恢复步骤：**
  1. 在所有 Linux 桌面端与 `orca-server` 主机安装 `libsecret-tools`，确认 `command -v secret-tool` 成功返回。
  2. 迁移外部智能体历史对话时，经由 E2EE WebSocket（在 `e2ee_auth` 声明包含 `agentSession.create.message.v1` 的 `clientCapabilities`）接入并以 `atRest`（`runtimeFence == 1`）模式落盘，避免冲突；遇到声明 `transcriptImport: null` 的提供方（`codebuddy`）直接跳过而非强行绕过上游限制。
  3. 保持桌面端（`~/.config/orca`）为 `0` 本地仓库与 `0` 本地对话，将本机 `orca-server` 通过 Tailscale（`100.x.y.z:6867`）配对接入桌面端，并配置 `orca_desktop_default_runtime_environment_name`（`--default-environment-name`），使桌面端即便在界面仍展示 `Local Linux` 的情况下仍默认连接 `orca-server`。
  4. 若手机误连至桌面端（出现 `0.0.0.0:6768` 或主机嵌套），在手机端删除旧桌面连接，清理桌面 `~/.config/orca/orca-devices.json` 中活跃的 `pairingReach == "network"` 设备并重启桌面端收回 `127.0.0.1`，随后直接在各台 `orca-server` 运行 `orca-server-cli pair --mobile --address <TAILSCALE_IPV4>` 重新扫码直连（严禁经 `pairing.delegatedMobileDevice.createOffer` 提权）。

## `ERR_PASEO_PROVIDER_MISSING` — 已安装的 Coding Agent 不可用（启用 Paseo 时适用）

- **故障现象：** Agent CLI 在交互终端下可正常运行（如 `codex --version` 或 `opencode --version`），但在启用 `paseo` 或 `both` 时 `paseo`（或 `STAGE_3_AGENTS`）报告未检测到可用提供方或 `unavailable`。
- **根本原因：** `paseo` 守护进程在 `~/.local/bin` 尚未加入服务环境 `PATH` 前就已启动，或 `PATH` 中残留了失效的重复二进制包装器。
- **恢复步骤：**
  1. 执行 `which -a codex claude pi agy opencode codebuddy` 检查所有可见路径。
  2. 使用 `trash-put` 移除 `~/.local/bin` 之外的陈旧重复二进制或失效包装脚本。
  3. 重新加载并重启 Paseo 服务（`systemctl --user restart paseo` 或 `sudo systemctl restart paseo`），随后通过 `paseo ls` 或 `env_doctor_probe --stage 5` 复核。

## `ERR_PASEO_UNSAFE_BIND` — Paseo 违规监听在 `0.0.0.0` 或 `::`（启用 Paseo 时适用）

- **故障现象：** 在启用 Paseo（`paseo` 或 `both`）时 `STAGE_5_CONTROL_PLANE` 报 `ERR_PASEO_UNSAFE_BIND` 失败。
- **根本原因：** `~/.paseo/config.json` 将 `daemon.listen` 设置为了 `0.0.0.0` 或未受保护的局域网地址，或缺少有效的 `bcrypt` 密码哈希。
- **恢复步骤：**
  - **路径 A（Tailscale 模式）：** 通过 `tailscale ip -4` 获取精确的 `tailscale0` IPv4 地址，将字符串字段 `daemon.listen` 严格设置为 `"<TAILSCALE_IPV4>:6768"`，并通过 `paseo daemon set-password` 将 bcrypt 哈希写入 `daemon.auth.password`。
  - **路径 B（官方中继模式）：** 将字符串字段 `daemon.listen` 严格设置为 `"127.0.0.1:6768"`，开启 `daemon.relay.enabled = true`，通过 `paseo daemon set-password` 设置 `daemon.auth.password` bcrypt 哈希，并运行 `paseo pair --relay` 获取配对二维码或链接。

## `ERR_TAILSCALE_RELAY_ONLY` — 手机端长期卡在高延迟 DERP 中继链路

- **故障现象：** `tailscale ping <mobile-peer>` 始终停留在 `via DERP(...)`，无法升级为直接 UDP 点对点连接。
- **恢复步骤：**
  1. 在 `/etc/default/tailscaled` 中固定 UDP 端口（`tailscale_client_port`，如 `41641/udp`），并在主机防火墙与路由器端口转发中放行该 UDP 端口。
  2. 在路由器中关闭对称型 NAT（Symmetric NAT）与 SIP ALG。
  3. 若移动蜂窝网络运营商强制阻断 UDP 打洞且仅需单机本地使用，可将 Orca 设为 `orca_bind_mode: "loopback"`；若需移动端访问 Paseo，可保留 Tailscale DERP 或切换至启用强密码保护的**路径 B（Paseo 官方中继服务）**。

## `ERR_BROWSE_EXTENSION_DISCONNECTED` — OpenCode `browse` 未与浏览器扩展建立连接

- **故障现象：** `browse status` 显示浏览器扩展离线或 `19988` 端口未就绪。
- **恢复步骤：**
  1. 确认 `~/.local/bin/browse --version` 版本为 `0.1.0` 或更高。
  2. 在桌面图形会话终端中运行 `~/.local/bin/browse install`（或 `browse pair`），并在 Chrome 或 Edge 扩展管理页确认 **OpenCode Browse** 扩展已启用。
  3. 运行 `browse status` 确认扩展 WebSocket 握手成功。
