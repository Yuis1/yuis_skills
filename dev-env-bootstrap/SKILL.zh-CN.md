---
name: dev-env-bootstrap
description: Bootstrap a multi-agent integrated development environment across Linux and Windows (PowerShell 7, Git Bash, WSL2), domestic mirrors, split-tunnel proxies (ShellCrash, v2rayA, v2rayN), Coding Agents, optional Orca (recommended) and/or Paseo control planes with strict private-bind, telemetry-off, and Tailscale-first defaults, Tailscale overlay networking, local Ansible IaC control plane, and canonical project directory contracts. Run during initial machine setup only; self-ejects after verification.
---

[English](SKILL.md) | [简体中文](SKILL.zh-CN.md)

# 多 Agents 集成编程环境自举与初始化向导

本技能是一套 **`bootstrap-only`（仅初始化阶段挂载运行）** 的环境自举编排器与向导工具集。它将一台裸 Linux 或 Windows 工作站收敛为受本地基础设施即代码（`Ansible`）控制面纳管、具备规范化工程目录契约的多智能体协同编程环境。当全部阶段通过真实协议探针验收后，技能会自动解除自身在日常技能目录（`~/.agents/skills` 与 `~/.claude/skills`）中的符号链接，确保日常编码会话保持零初始化上下文负担。

## 安全与带外机密采集边界

- **禁止在聊天窗口采集凭据：** 严禁让用户在与 AI 的聊天对话框中粘贴连接密码、API Key、代理订阅链接或 Tailscale 认证密钥。必须引导用户在本地终端运行 `scripts/bootstrap-wizard.sh`（Windows 下为 `scripts/bootstrap-wizard.ps1`），通过 `ask_secret` 无回显输入直接写入 `<WORKSPACE_ROOT>/ops/.local-secrets/` 下的 `0600` 受限文件。
- **私网监听、禁遥测与单权威隔离边界：** Orca 与 Paseo 仅允许绑定回环地址（`127.0.0.1`、`::1`）或当前 `tailscale0` IPv4（`100.x.y.z`），严禁暴露 `0.0.0.0`、`::` 或开放局域网接口。Orca 强制开启 `--refuse-public`、`--no-pairing`、`ORCA_TELEMETRY_DISABLED=1`、`DO_NOT_TRACK=1` 与隔离权威服务端目录 `ORCA_USER_DATA_PATH=~/.local/share/orca-server`（配合瘦客户端桌面 `~/.config/orca`，将 `activeRuntimeEnvironmentId` 固定至已配对服务端并保持 `0` 个活跃入站 `pairingReach == "network"` 设备以确保桌面仅监听 `127.0.0.1`），手机仅直接配对无头 `orca-server`（`<TAILSCALE_IPV4>:6867`、`--refuse-public`）；允许按需登录官方 Orca 账号，同时保留本地 `gh`/`glab` CLI 处理 Git；将 `mobilePairingConnectionMode` 收敛为 `local-only`（优先 Tailscale/局域网直连而非 Orca Relay），并在 Linux 下保留 `/usr/bin/orca`（GNOME 屏幕阅读器）不被覆盖，改用 `orca-linux.AppImage`/`orca-ide` 与 `orca-server-cli`。
- **可恢复删除护栏优先：** 在执行自动化收敛脚本前，优先部署并启用 `trash-cli` 与破坏性命令守卫（`dcg`）。严禁将 `rm` 设置为 `trash` 的 Shell 别名；所有清理脚本必须显式调用 `trash-put`。

## 严格自举依赖次序

必须严格按照下述因果依赖链条顺序推进初始化，严禁倒置阶段（例如：严禁在配置国内镜像前拉取 npm/pip 运行时，严禁在各 Coding Agent CLI 就绪并进入 `PATH` 前启动 Orca 或 Paseo，严禁在 `tailscale0` 获得 IPv4 地址前将 Orca 或 Paseo 绑定到 Tailscale 接口）。完整依赖拓扑与阶段不变量详见 [references/BOOTSTRAP_DAG.zh-CN.md](references/BOOTSTRAP_DAG.zh-CN.md)。

1. **Stage 0 — 宿主终端、基础工具链与安全护栏底座：**
   - **Windows：** 检测并引导升级至最新版 **PowerShell 7 (`pwsh`)** 与 **Git for Windows (`Git Bash`)**（及可选的 `WSL2`），强制收敛无 BOM UTF-8、`core.autocrlf=false`、`core.longpaths=true` 与 OpenSSH Agent 自启。
   - **Linux：** 核验基础工具链（`curl`、`git`、`python3`、`jq`、`unzip`、`systemd`），安装 `trash-cli` 并部署 `dcg` 静态拦截守卫。
2. **Stage 1 — 先配国内镜像加速，后起分流代理底座：**
   - **1A（国内镜像先行）：** 率先配置系统与开发语言国内镜像（`apt`/`winget`、`npm`、`pip`/`uv`、`cargo`、`GOPROXY`、Docker Registry 镜像、Flutter 国内镜像），确保基础运行时无需等待代理即可满速下载。
   - **1B（科学分流代理）：** 引导在 Linux 部署 **ShellCrash** 或 **v2rayA**，或在 Windows 配置 **v2rayN**（TUN 模式或开启局域网端口共享供 WSL2 与 Git Bash 复用）。实测验证分流路由：国内镜像源直连不绕行，海外 AI API 与 GitHub 端点经由代理完成低延迟 TLS 握手（并将内部或私有 Git 域名如 `git.internal.example` 加入 `NO_PROXY` 直连）。
3. **Stage 2 — 规范化工作区目录拓扑与本地 Ansible IaC 控制面骨架：**
   - 建立干净的顶层开发根目录（Linux/macOS 为 `~/dev/<namespace>`，Windows 为 `D:\dev\<namespace>`），彻底杜绝在 `Desktop`、`Downloads`、`/tmp` 或含空格/中文路径下散乱建项。
   - 运行 `scripts/init-workspace-contract.sh` 创建集中式工作树池（`~/dev/<namespace>/.worktrees`）、本地 Ansible 控制面（从 `templates/ops-skeleton/` 实例化至 `~/dev/<namespace>/ops`）以及 `.local-secrets/`（`0700` 权限目录与 `*.example` 掩码模板）。
   - 按需运行 `scripts/init-project-skeleton.sh` 生成符合多 Agent 协同工程契约的新项目骨架（`0_product/`、`1_dev/`、`2_operation/`、`DIRECTORY_CONVENTIONS.md`、`packages/contracts/`、`apps/`、`services/`、`deploy/`、`dev/tests/`、`AGENTS.md`、`BACKLOG.md`）。详见 [references/WORKSPACE_CONTRACT.zh-CN.md](references/WORKSPACE_CONTRACT.zh-CN.md)。
4. **Stage 3 — 核心语言运行时、Coding Agent CLIs 与统一指令资产挂载：**
   - 依托 Stage 1A 镜像安装用户级 Node.js（`~/.local` npm 前缀或 `nvm`）与 Python `uv`。
   - 将所选 Coding Agent CLIs 统一安装至 `~/.local/bin`：**Codex CLI**（`@openai/codex`）、**Claude Code**（`@anthropic-ai/claude-code`）、**Pi Coding Agent**（`@earendil-works/pi-coding-agent`）、**Antigravity CLI**（`agy`）、**OpenCode**（`opencode` + `@opencode/browse` 0.1.0+ 原生 Rust 真实浏览器桥接扩展）以及 **CodeBuddy Code**（`@tencent-ai/codebuddy-code`）。
   - 引导完成带外鉴权（OAuth 登录或将 API Key 录入 `.local-secrets/agents.env`）。
   - 将 `<WORKSPACE_ROOT>/skills` 中的权威全局指令与技能集单向软链接至 `~/.codex/AGENTS.md`、`~/.claude/CLAUDE.md`、`~/.pi/agent/AGENTS.md`、`~/.config/opencode/AGENTS.md`、`~/.gemini/AGENTS.md`、`~/.codebuddy/CODEBUDDY.md`、`~/.agents/skills` 与 `~/.claude/skills`。
5. **Stage 4 — 覆盖网络（`Tailscale`）、纯回环或 Paseo 官方中继模式：**
   - **路径 A（跨设备/移动端远程接入推荐 — Tailscale 组网直连）：** 安装并登录 Tailscale（`tailscaled` / `tailscale up`），固定 UDP 监听端口辅助 NAT 打洞，并在进入 Stage 5 将 Orca 或 Paseo 绑定至 Tailscale 前确认 `tailscale0` 已持有 `100.x.y.z` IPv4 地址。
   - **纯回环与路径 B（单机 Orca / Paseo 官方中继兜底）：** 单机使用 Orca 时仅需绑定 `127.0.0.1`（`loopback` 模式），无需安装 Tailscale 或任何云端中继；若选择 Paseo 且不使用 Tailscale，则将 Paseo 严格绑定在 `127.0.0.1` 并启用加密官方中继完成移动端配对。
6. **Stage 5 — 可选 Agent 控制面（优先推荐 Orca，Paseo 可选）：**
   - 当 Stage 3 所有 CLI 就绪后，选择 `CONTROL_PLANE_CHOICE`：**`orca`**（推荐）、**`paseo`**（可选）、**`both`**（`6867` + `6768` 端口）或 **`none`**（纯 CLI）。
   - **Orca（优先推荐）：** Linux 桌面端优先从 [Orca Releases](https://github.com/stablyai/orca/releases) 下载官方无特权 `orca-linux.AppImage` 至用户可写的 `~/.local/opt/orca/orca-linux.AppImage`（`0755`，确保 `libfuse2t64`/`libfuse2`、`libsecret-tools` / `secret-tool` 供 Linux Antigravity 钥匙串账号读取使用，及 `apparmor_restrict_unprivileged_userns=1` 时的 `/etc/apparmor.d/orca-appimage`，实现免 `sudo` 自动更新），由 fail-open 包装脚本 `~/.local/bin/orca-desktop-launch` 启动；无头服务端安装 `orca-server`（`~/.local/bin/orca-server-cli`，端口 `6867`，`KillMode=process`，设置 `ORCA_SERVE_APPIMAGE`、安装 `libsecret-tools`，在 `orca-server.service` 启用 `--supervise --no-pairing --bind <IP> --pairing-address <IP> --port 6867 --refuse-public`）。同时向桌面端与 `orca-server.service` 注入 fail-open 代理、包含 `100.64.0.0/10`/`.ts.net`/内部 Git 域名的 `NO_PROXY` 以及 `NODE_USE_ENV_PROXY=1`，保障自动更新及本地/远端 Coding Agents（`agy acp`、`codex`、`claude`）正常连通。硬性阻断遥测（`ORCA_TELEMETRY_DISABLED=1`、`DO_NOT_TRACK=1`）同时允许按需登录官方 Orca 账号；严格践行**单权威服务端 + 瘦客户端桌面**架构：所有仓库/工作树（开启 `--external-worktree-visibility show`）与聊天均收敛在 `orca-server`，保持桌面端（`~/.config/orca`）为 `0` 本地仓库与 `0` 本地对话（执行 `project setup-delete` / `project remove` 后等待 `3s` 防抖落盘再关闭回环服务端），通过 `orca-server-cli pair --address <TAILSCALE_IPV4> --rotate --json` 与 `ORCA_USER_DATA_PATH="$HOME/.config/orca" orca-server-cli environment add --name <host> --pairing-code <url> --json` 将本机（`<TAILSCALE_IPV4>:6867`）及对端 `orca-server` 配对至桌面端（未图形首登的 Linux 桌面端先继承 D-Bus/XDG 环境变量在 `xvfb-run -a` 下初始化一次再配对；`--no-pairing` 仅抑制启动弹窗），并运行 `orca-set-mobile-connection-mode.py` 将 `mobilePairingConnectionMode` 收敛为 `local-only`（自定义地址保持 `null`）且通过 `orca_desktop_default_runtime_environment_name`（`--default-environment-name`）固定 `activeRuntimeEnvironmentId`（因桌面界面无法隐藏 `Local Linux`）。手机端须在各无头 `orca-server` 直接执行 `orca-server-cli pair --mobile --address <TAILSCALE_IPV4>` 完成 `local-only` 直连配对，**严禁**配对到瘦客户端桌面 `~/.config/orca` 或经桌面端提权（`pairing.delegatedMobileDevice.createOffer`）——桌面入站 `pairingReach == "network"` 设备会触发内置 WebSocket 放宽至 `0.0.0.0:6768`、通过 `mobile.desktop-relay.v1` + `pairing.delegatedMobileDevice.sync`（`parentDeviceId`）制造多机嵌套视图，且桌面提权设备携带 `forkedFrom`，脱离桌面时会被 `revokeDevicesNow` 级联吊销。导入外部历史对话时，经由 E2EE WebSocket 在 `e2ee_auth` 声明包含 `agentSession.create.message.v1` 的完整 `clientCapabilities` 以 `atRest`（`runtimeFence == 1`）方式安全接管，避免 Fence-1 `agent_session_provider_handle_invalid` 冲突，并跳过声明 `transcriptImport: null` 的提供方（如 `codebuddy`）。通过 `skills install` 原样全局精简安装 5 项核心官方技能（`orca-cli` 含内置浏览器、`orca-computer-use`、`orchestration`、`orca-emulator`、`orca-emulator-android`，内置浏览器无需单独安装），并可按需复制 `templates/orca/orca.yaml.example` 配置工作树初始化与归档钩子。
   - **Paseo（可选）：** 安装 `@getpaseo/cli`（`~/.local/bin/paseo`），无回显采集经 `bcrypt` 轮数 `12` 加密的密码，写入 `0600` `~/.paseo/config.json`（含字符串 `daemon.listen` `127.0.0.1` 或 `tailscale0` IP、端口 `6768` 与 `auth.password`），启动 `paseo.service` 并引导手机端配对。
7. **Stage 6 — 本地 Ansible IaC 收敛固化、端到端总探针验收与向导自退场：**
   - 将本机收敛参数（含 `ops_control_plane_choice`、`ops_enable_orca_desktop`、`ops_enable_orca_server`、`ops_enable_paseo_daemon`）写入 `<WORKSPACE_ROOT>/ops/host_vars/local-workstation.yml` 与 `group_vars/all/main.yml`，并通过 `ansible-playbook --syntax-check`。
   - 运行独立外部裁判探针 `scripts/env_doctor_probe.sh`（或 `scripts/env_doctor_probe.ps1`）。
   - 全部绿灯后执行 `scripts/self-eject.sh`，将向导归档至 `<WORKSPACE_ROOT>/ops/bootstrap/dev-env-bootstrap` 并从 `~/.agents/skills` 与 `~/.claude/skills` 移除软链接。

## 交互式执行入口

在技能目录下直接运行交互式向导与诊断探针：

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

在 Windows PowerShell 7 (`pwsh`) 下运行：

```powershell
pwsh -ExecutionPolicy Bypass -File .\scripts\bootstrap-wizard.ps1 -WorkspaceRoot "D:\dev\main"
pwsh -ExecutionPolicy Bypass -File .\scripts\env_doctor_probe.ps1 -WorkspaceRoot "D:\dev\main" -Json
```

## 外部裁判验收机制

严禁凭模型口头自评宣布环境就绪，每次运行必须经由以下外部确定性裁判放行：

1. **运行时协议探针裁判：** `scripts/env_doctor_probe.sh`（或 `.ps1`）实测工作区权限、国内镜像、代理分流 TLS、Agent CLI 可用性、所选 Stage 5 安全姿态（`6867` 端口 Orca 隐私/隔离/零全接口绑定/`0755` AppImage/`libfuse.so.2`/`local-only`、`6768` 端口 Paseo `0600`/`bcrypt`/零全接口绑定，或 `none` 跳过）及 Ansible 语法。
2. **构件与零泄漏静态裁判（供维护者使用）：** `python3 scripts/verify_no_leaks.py` 与 `bash scripts/verify_bootstrap_artifacts.sh`，确保零本机隐私/密钥残留且全部脚本与模板 100% 通过语法检查。

## 按需渐进阅读参考

- 在跨 Linux、Windows 或 WSL2 规划与恢复初始化阶段时，读取 [references/BOOTSTRAP_DAG.zh-CN.md](references/BOOTSTRAP_DAG.zh-CN.md)。
- 在建立工作区目录、`.worktrees` 池或绿地项目骨架时，读取 [references/WORKSPACE_CONTRACT.zh-CN.md](references/WORKSPACE_CONTRACT.zh-CN.md)。
- 仅当某个阶段探针返回具体故障码时，按故障码读取 [references/TROUBLESHOOTING.zh-CN.md](references/TROUBLESHOOTING.zh-CN.md) 对应章节。
