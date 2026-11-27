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
  - **Linux（`ShellCrash` / `v2rayA`）：** 确认 TUN 或 TProxy 分流模式已设置为绕过中国大陆域名与 IP（`CN Direct / Rule Mode`，即绕过中国大陆规则分流模式），并确认本地 HTTP/SOCKS 端口（`7890` / `20171`）已在 `127.0.0.1` 监听。
  - **Windows + WSL2（`v2rayN`）：** 若使用 WSL2 NAT 模式，需在 v2rayN 中勾选**“允许来自局域网的连接”**；或推荐在 `%USERPROFILE%\.wslconfig` 中开启 `networkingMode=mirrored` 镜像网络模式，使 WSL2 与 Windows 宿主机直接共享 `127.0.0.1:<proxy_port>`。

## `ERR_PASEO_PROVIDER_MISSING` — 已安装的 Coding Agent 在 Paseo 中显示 `unavailable`

- **故障现象：** Agent CLI 在交互终端下可正常运行（如 `codex --version` 或 `opencode --version`），但 Paseo 内该提供方状态为 `unavailable`。
- **根本原因：** Paseo 守护进程在 `~/.local/bin` 尚未加入服务环境 `PATH` 前就已启动，或 `PATH` 中残留了失效的重复二进制包装器。
- **恢复步骤：**
  1. 执行 `which -a codex claude pi agy opencode codebuddy` 检查所有可见路径。
  2. 使用 `trash-put` 移除 `~/.local/bin` 之外的陈旧重复二进制或失效包装脚本。
  3. 重新加载并重启 Paseo 服务（`systemctl --user restart paseo` 或 `sudo systemctl restart paseo`），随后通过 `paseo ls` 或 `env_doctor_probe --stage 5` 复核。

## `ERR_PASEO_UNSAFE_BIND` — Paseo 违规监听在 `0.0.0.0` 或 `::`

- **故障现象：** `STAGE_5_PASEO` 报 `ERR_PASEO_UNSAFE_BIND` 失败。
- **根本原因：** `~/.paseo/config.json` 将 `daemon.listen` 设置为了 `0.0.0.0` 或未受保护的局域网地址。
- **恢复步骤：**
  - **路径 A（Tailscale 模式）：** 通过 `tailscale ip -4` 获取精确的 `tailscale0` IPv4 地址，将字符串字段 `daemon.listen` 严格设置为 `"<TAILSCALE_IPV4>:6768"`，并通过 `paseo daemon set-password` 将 bcrypt 哈希写入 `daemon.auth.password`。
  - **路径 B（官方中继模式）：** 将字符串字段 `daemon.listen` 严格设置为 `"127.0.0.1:6768"`，开启 `daemon.relay.enabled = true`，通过 `paseo daemon set-password` 设置 `daemon.auth.password` bcrypt 哈希，并运行 `paseo pair --relay` 获取配对二维码或链接。

## `ERR_TAILSCALE_RELAY_ONLY` — 手机端长期卡在高延迟 DERP 中继链路

- **故障现象：** `tailscale ping <mobile-peer>` 始终停留在 `via DERP(...)`，无法升级为直接 UDP 点对点连接。
- **恢复步骤：**
  1. 在 `/etc/default/tailscaled` 中固定 UDP 端口（`tailscale_client_port`，如 `41641/udp`），并在主机防火墙与路由器端口转发中放行该 UDP 端口。
  2. 在路由器中关闭对称型 NAT（Symmetric NAT）与 SIP ALG。
  3. 若移动蜂窝网络运营商强制阻断 UDP 打洞，可保留 Tailscale DERP 通路，或将手机 Paseo App 切换至启用强密码保护的**路径 B（Paseo 官方中继服务）**。

## `ERR_BROWSE_EXTENSION_DISCONNECTED` — OpenCode `browse` 未与浏览器扩展建立连接

- **故障现象：** `browse status` 显示浏览器扩展离线或 `19988` 端口未就绪。
- **恢复步骤：**
  1. 确认 `~/.local/bin/browse --version` 版本为 `0.1.0` 或更高。
  2. 在桌面图形会话终端中运行 `~/.local/bin/browse install`（或 `browse pair`），并在 Chrome 或 Edge 扩展管理页确认 **OpenCode Browse** 扩展已启用。
  3. 运行 `browse status` 确认扩展 WebSocket 握手成功。
