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
    S3 --> S4["Stage 4: Mobile Connectivity Mode (Path A: Tailscale tailscale0 IP / Path B: Official Relay)"]
    S3 --> S5["Stage 5: Paseo Daemon Service, Password Auth & Mobile Pairing"]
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
   - Coding Agents、代理订阅、Tailscale 密钥以及 Paseo 连接密码都需要安全的持久化落盘位置与统一的 `AGENTS.md` 指令源。提前建立 `<WORKSPACE_ROOT>/ops/.local-secrets/`（`0700`）并检出 `<WORKSPACE_ROOT>/skills`，能为后续阶段提供唯一权威的本地机密库与指令源，避免凭据散落在临时文件中。
4. **Stage 3（Coding Agent CLIs 进入 `PATH`）先于 Stage 5（Paseo Daemon 启动）：**
   - `paseo` 守护进程在启动时会扫描其运行环境 `PATH`（`~/.local/bin`、`/usr/local/bin`）以发现可用的 Agent 提供方（`codex`、`claude`、`pi`、`antigravity`、`opencode`、`codebuddy-code`）。
   - 如果在安装各 Coding Agent CLI 前就启动 Paseo，或者将 Agent 装入未导出的私有包管理器目录而未重启服务，对应提供方在 Paseo 内会一直处于 `unavailable` 状态。
5. **Stage 4（`tailscale0` IPv4 就绪）先于 Stage 5（Paseo 监听地址绑定）：**
   - 为严格落实“零局域网裸奔”安全边界，Paseo 仅绑定 `127.0.0.1` 以及（当选择路径 A 时）本机 `tailscale0` 的精确 IPv4 地址（`100.x.y.z`）。
   - 若在 `tailscaled` 完成登录且 `tailscale0` 获得 IP 之前尝试绑定 Tailscale 地址，守护进程要么因 `EADDRNOTAVAIL` 启动失败，要么诱使操作者错误退回 `0.0.0.0` 全接口监听（严格禁止）。

## 阶段断点回执契约

每个阶段仅在其真实协议探针通过后，才将完成回执写入 `<WORKSPACE_ROOT>/ops/.local-secrets/.bootstrap-state.json`（`0600`）：

| 阶段 ID | 必需前置阶段 | 实时探针命令 | 通过判定准则 |
| --- | --- | --- | --- |
| `STAGE_0_OS` | 无 | `env_doctor_probe --stage 0` | `git`、`python3`/`pwsh` 就绪；`core.autocrlf=false`；Linux 下 `trash-put` 可用 |
| `STAGE_1A_MIRRORS` | `STAGE_0_OS` | `env_doctor_probe --stage 1a` | `~/.npmrc` 与 `pip.conf` 已配置；国内镜像源元数据请求响应 < 3s |
| `STAGE_1B_PROXY` | `STAGE_1A_MIRRORS` | `env_doctor_probe --stage 1b` | 海外 AI/GitHub 端点经由代理 TLS 握手成功；国内镜像保持直连 |
| `STAGE_2_WORKSPACE` | `STAGE_1B_PROXY` | `env_doctor_probe --stage 2` | `<WORKSPACE_ROOT>`、`.worktrees`、`ops/` 与 `.local-secrets/`（`0700`）已建立 |
| `STAGE_3_AGENTS` | `STAGE_1A_MIRRORS`, `STAGE_1B_PROXY`, `STAGE_2_WORKSPACE` | `env_doctor_probe --stage 3` | 所选 Agent CLI 可在 `~/.local/bin` 解析；全局 `AGENTS.md` 与技能软链已对齐 |
| `STAGE_4_NETWORK` | `STAGE_3_AGENTS` | `env_doctor_probe --stage 4` | 路径 A：`tailscale status` 在线且持有 `100.x.y.z`；路径 B：`RELAY_MODE=official` |
| `STAGE_5_PASEO` | `STAGE_3_AGENTS`, `STAGE_4_NETWORK` | `env_doctor_probe --stage 5` | `paseo` 服务活跃；无 `0.0.0.0` 监听；密码鉴权生效；Provider 列表正常 |
| `STAGE_6_IAC` | `STAGE_5_PASEO` | `env_doctor_probe --stage 6` | `ansible-playbook --syntax-check` 通过；总诊断报告全绿；向导完成自退场 |
