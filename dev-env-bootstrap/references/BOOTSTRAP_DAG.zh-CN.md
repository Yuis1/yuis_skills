[English](BOOTSTRAP_DAG.md) | [简体中文](BOOTSTRAP_DAG.zh-CN.md)

# 自举依赖拓扑与阶段不变量

如果按随意顺序安装开发工具，多智能体工作站初始化极易在网络超时、二进制不可见或监听绑定失败上卡死。必须严格遵循以下因果依赖图（`Stage 0 → Stage 6`），确保每一阶段都建立在已验证的前置条件之上。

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

## 为什么自举次序不可妥协

1. **Stage 0 先于 Stage 1–6（终端与文件系统安全基线）：**
   - 在 Windows 上，旧版 Windows PowerShell 5.1 默认采用 UTF-16LE/GBK 编码且缺少现代跨平台管道特性，而 Git 默认配置会通过 `CRLF` 自动转换（`core.autocrlf=true`）损坏 Shell 脚本，并在深层 Monorepo 路径上触发路径超长报错（`core.longpaths=false`）。率先升级 **PowerShell 7 (`pwsh`)** 与 **Git for Windows (`Git Bash`)** 可彻底根除后续所有阶段的编码与路径故障。
   - 在 Linux 上，率先部署 `trash-cli` 与破坏性命令守卫（`dcg`），才能保证自举过程中的任何旧配置替换或重复二进制清理都可逆、可恢复。
2. **Stage 1A（国内镜像源）先于 Stage 1B（分流代理）与 Stage 3（运行时安装）：**
   - 在国内网络环境的一台裸机上，代理客户端与语言运行时（`Node.js`、`uv`、`Ansible`、`Docker`）最初都不存在。率先配置国内软件仓库镜像，能让 `apt`、`winget`、`npm`、`pip`/`uv` 与 `Docker` 在代理尚未启动前就满速拉取基础运行时。
   - 当 **Stage 1B（分流代理）** 启动后，国内镜像源继续保持直连（`DIRECT`），而海外 AI 接口（`api.openai.com`、`api.anthropic.com`、`generativelanguage.googleapis.com`、`github.com`）走代理隧道，避免全局代理拖慢国内下载或劫持局域网流量。
3. **Stage 2（工作区契约与 `.local-secrets/`）先于 Stage 3–5（凭据录入与 IaC）：**
   - Coding Agents、代理订阅、Tailscale 密钥以及可选 Paseo 鉴权信息都需要安全的持久化落盘位置与统一的 `AGENTS.md` 指令源。提前建立 `<WORKSPACE_ROOT>/ops/.local-secrets/`（`0700`）并检出 `<WORKSPACE_ROOT>/skills`，能为后续阶段提供唯一权威的本地机密库与指令源，避免凭据散落在临时文件中。
4. **Stage 3（Coding Agent CLIs 进入 `PATH`）先于 Stage 5（Orca / Paseo 控制面启动）：**
   - Orca 与 `paseo` 守护进程启动时都会检索环境变量 `PATH`（`~/.local/bin`、`/usr/local/bin`）以解析已安装的 Coding Agent CLI（`codex`、`claude`、`pi`、`antigravity`、`opencode`、`codebuddy-code`）。
   - 在配置 Stage 5 之前率先将 Agent 二进制安装到 `~/.local/bin`，可避免 Paseo 中出现 `unavailable` 或 Orca 中找不到可执行运行时的故障。
5. **Stage 4（覆盖网络与进程/数据隔离）先于 Stage 5（Orca / Paseo 监听地址绑定）：**
   - Orca 与 Paseo 均严格限定绑定 `127.0.0.1` 或本机已校验的 `tailscale0` IPv4（`100.x.y.z`）；严禁在 `tailscale0` 就绪前启动远端监听，否则服务会因 `EADDRNOTAVAIL` 失败或诱使操作者误开危险的 `0.0.0.0` 监听。Orca 强制开启 `--refuse-public --no-pairing`，Paseo 强制使用 `bcrypt` 密码鉴权（`--no-pairing` 仅关闭启动弹窗，多台 Tailscale 桌面端仍可通过 `orca-server-cli pair --address <TAILSCALE_IPV4> --rotate --json` 动态配对）。
   - 在 Linux 下，Orca 通过将桌面端保持为 `orca-linux.AppImage`/`orca-ide`（用户可写 `~/.local/opt/orca/orca-linux.AppImage` 经 fail-open `~/.local/bin/orca-desktop-launch` 启动以实现免 `sudo` 自动更新）、无头服务端落位至 `~/.local/bin/orca-server-cli`（注入 `ORCA_SERVE_APPIMAGE`）避开 `/usr/bin/orca`（GNOME 屏幕阅读器）命名冲突；全 Linux 节点安装 `libsecret-tools`（`secret-tool`）支撑 Antigravity 钥匙串账号读取（`accounts.antigravityReadCurrent` / `accounts.antigravityList`）；通过 `ORCA_USER_DATA_PATH=~/.local/share/orca-server`（启用 `--external-worktree-visibility show`）作为唯一权威状态与瘦客户端桌面 `~/.config/orca` 隔离（配合 `KillMode=process`，防止 `orcad.lock` 锁冲突及关闭桌面端时误杀无头会话），桌面端保持 `0` 本地仓库与 `0` 本地对话（执行 `project setup-delete` / `project remove` 后等待 `3s` 防抖落盘）；向桌面端与 `orca-server.service` 统一注入代理环境变量、`NODE_USE_ENV_PROXY=1` 及包含 `100.64.0.0/10`/`.ts.net`/内部 Git 域名的 `NO_PROXY`；强制注入 `ORCA_TELEMETRY_DISABLED=1` 与 `DO_NOT_TRACK=1`（同时允许按需登录官方 Orca 账号），将本机（`<TAILSCALE_IPV4>:6867`）及对端 `orca-server` 配对至桌面端，并将 `mobilePairingConnectionMode` 收敛为 `local-only`（`mobilePairingCustomAddress` 保持 `null`，优先 Tailscale 而非 Orca Relay），同时经由 `orca_desktop_default_runtime_environment_name`（`--default-environment-name`）固定 `activeRuntimeEnvironmentId`（规避 UI 无法隐藏 `Local Linux` 的问题）。手机须直接在无头 `orca-server` 执行 `orca-server-cli pair --mobile --address <TAILSCALE_IPV4>` 配对（严禁配对至桌面端 `~/.config/orca` 或经 `pairing.delegatedMobileDevice.createOffer` 提权），使桌面保留 `0` 个活跃 `pairingReach == "network"` 设备（杜绝 `0.0.0.0:6768` 宽监听、`mobile.desktop-relay.v1` + `pairing.delegatedMobileDevice.sync` 写入 `parentDeviceId` 引起主机嵌套，以及清理桌面设备时因 `forkedFrom` 触发 `revokeDevicesNow` 级联吊销）。迁移外部历史对话须经由 E2EE WebSocket 在 `e2ee_auth` 声明包含 `agentSession.create.message.v1` 的 `clientCapabilities` 以 `atRest`（`runtimeFence == 1`）模式安全接入，避免 Fence-1 `agent_session_provider_handle_invalid` 冲突，并跳过 `transcriptImport: null` 提供方（`codebuddy`）。

## 阶段断点回执契约

每个阶段仅在其真实协议探针通过后，才将完成回执写入 `<WORKSPACE_ROOT>/ops/.local-secrets/.bootstrap-state.json`（`0600`）：

| 阶段 ID | 必需前置阶段 | 实时探针命令 | 通过判定准则 |
| --- | --- | --- | --- |
| `STAGE_0_OS` | 无 | `env_doctor_probe --stage 0` | `git`、`python3`/`pwsh` 就绪；`core.autocrlf=false`；Linux 下 `trash-put` 可用 |
| `STAGE_1A_MIRRORS` | `STAGE_0_OS` | `env_doctor_probe --stage 1a` | `~/.npmrc` 与 `pip.conf` 已配置；国内镜像源元数据请求响应 < 3s |
| `STAGE_1B_PROXY` | `STAGE_1A_MIRRORS` | `env_doctor_probe --stage 1b` | 海外 AI/GitHub 端点经由代理 TLS 握手成功；国内镜像保持直连 |
| `STAGE_2_WORKSPACE` | `STAGE_1B_PROXY` | `env_doctor_probe --stage 2` | `<WORKSPACE_ROOT>`、`.worktrees`、`ops/` 与 `.local-secrets/`（`0700`）已建立 |
| `STAGE_3_AGENTS` | `STAGE_1A_MIRRORS`, `STAGE_1B_PROXY`, `STAGE_2_WORKSPACE` | `env_doctor_probe --stage 3` | 所选 Agent CLI 可在 `~/.local/bin` 解析；全局 `AGENTS.md` 与技能软链已对齐 |
| `STAGE_4_NETWORK` | `STAGE_3_AGENTS` | `env_doctor_probe --stage 4` | Tailscale 在线持有 `100.x.y.z`、纯本地 `loopback`、`RELAY_MODE=official` 或 `none` 跳过 |
| `STAGE_5_CONTROL_PLANE` | `STAGE_3_AGENTS`, `STAGE_4_NETWORK` | `env_doctor_probe --stage 5` | 所选控制面健康：Orca（关闭遥测、`--refuse-public`、隔离 `ORCA_USER_DATA_PATH`、`6867` 无 `0.0.0.0`、`0755` AppImage 与 `libfuse.so.2`、`local-only` Tailscale 默认连接）、可选 Paseo（`0600` 配置、`bcrypt` 鉴权、`6768` 无 `0.0.0.0`）、`both` 或 `none` |
| `STAGE_6_IAC` | `STAGE_5_CONTROL_PLANE` | `env_doctor_probe --stage 6` | `ansible-playbook --syntax-check` 通过；总诊断报告全绿；向导完成自退场 |
