[English](SKILL.md) | [简体中文](SKILL.zh-CN.md)

# 多 Agents 集成编程环境自举与初始化向导

本技能是一套 **`bootstrap-only`（仅初始化阶段挂载运行）** 的环境自举编排器与向导工具集。它将一台裸 Linux 或 Windows 工作站收敛为受本地基础设施即代码（`Ansible`）控制面纳管、具备规范化工程目录契约的多智能体协同编程环境。当全部阶段通过真实协议探针验收后，技能会自动解除自身在日常技能目录（`~/.agents/skills` 与 `~/.claude/skills`）中的符号链接，确保日常编码会话保持零初始化上下文负担。

## 安全与带外机密采集边界

- **禁止在聊天窗口采集凭据：** 严禁让用户在与 AI 的聊天对话框中粘贴连接密码、API Key、代理订阅链接或 Tailscale 认证密钥。必须引导用户在本地终端运行 `scripts/bootstrap-wizard.sh`（Windows 下为 `scripts/bootstrap-wizard.ps1`），通过 `ask_secret` 无回显输入直接写入 `<WORKSPACE_ROOT>/ops/.local-secrets/` 下的 `0600` 受限文件。
- **回环与 Tailscale 监听边界：** Paseo 与各 Agent 控制端默认仅绑定本地回环地址（`127.0.0.1`、`::1`）；启用移动端 Tailscale 远程接入时，仅允许追加绑定本机 `tailscale0` 网卡实际持有的 IPv4 地址（`100.x.y.z`）。严禁将任何 Agent 控制端绑定至 `0.0.0.0`、`::` 或无鉴权局域网接口。
- **可恢复删除护栏优先：** 在执行自动化收敛脚本前，优先部署并启用 `trash-cli` 与破坏性命令守卫（`dcg`）。严禁将 `rm` 设置为 `trash` 的 Shell 别名；所有清理脚本必须显式调用 `trash-put`。

## 严格自举依赖次序

必须严格按照下述因果依赖链条顺序推进初始化，严禁倒置阶段（例如：严禁在配置国内镜像前拉取 npm/pip 运行时，严禁在各 Coding Agent CLI 就绪并进入 `PATH` 前启动 Paseo 守护进程，严禁在 `tailscale0` 获得 IPv4 地址前将 Paseo 绑定到 Tailscale 接口）。完整依赖拓扑与阶段不变量详见 [references/BOOTSTRAP_DAG.zh-CN.md](references/BOOTSTRAP_DAG.zh-CN.md)。

1. **Stage 0 — 宿主终端、基础工具链与安全护栏底座：**
   - **Windows：** 检测并引导升级至最新版 **PowerShell 7 (`pwsh`)** 与 **Git for Windows (`Git Bash`)**（及可选的 `WSL2`），强制收敛无 BOM UTF-8、`core.autocrlf=false`、`core.longpaths=true` 与 OpenSSH Agent 自启。
   - **Linux：** 核验基础工具链（`curl`、`git`、`python3`、`jq`、`unzip`、`systemd`），安装 `trash-cli` 并部署 `dcg` 静态拦截守卫。
2. **Stage 1 — 先配国内镜像加速，后起分流代理底座：**
   - **1A（国内镜像先行）：** 率先配置系统与开发语言国内镜像（`apt`/`winget`、`npm`、`pip`/`uv`、`cargo`、`GOPROXY`、Docker Registry 镜像、Flutter 国内镜像），确保基础运行时无需等待代理即可满速下载。
   - **1B（科学分流代理）：** 引导在 Linux 部署 **ShellCrash** 或 **v2rayA**，或在 Windows 配置 **v2rayN**（TUN 模式或开启局域网端口共享供 WSL2 与 Git Bash 复用）。实测验证分流路由：国内镜像源直连不绕行，海外 AI API 与 GitHub 端点经由代理完成低延迟 TLS 握手。
3. **Stage 2 — 规范化工作区目录拓扑与本地 Ansible IaC 控制面骨架：**
   - 建立干净的顶层开发根目录（Linux/macOS 为 `~/dev/<namespace>`，Windows 为 `D:\dev\<namespace>`），彻底杜绝在 `Desktop`、`Downloads`、`/tmp` 或含空格/中文路径下散乱建项。
   - 运行 `scripts/init-workspace-contract.sh` 创建集中式工作树池（`~/dev/<namespace>/.worktrees`）、本地 Ansible 控制面（从 `templates/ops-skeleton/` 实例化至 `~/dev/<namespace>/ops`）以及 `.local-secrets/`（`0700` 权限目录与 `*.example` 掩码模板）。
   - 按需运行 `scripts/init-project-skeleton.sh` 生成符合多 Agent 协同工程契约的新项目骨架（`0_product/`、`1_dev/`、`2_operation/`、`DIRECTORY_CONVENTIONS.md`、`packages/contracts/`、`apps/`、`services/`、`deploy/`、`dev/tests/`、`AGENTS.md`、`BACKLOG.md`）。详见 [references/WORKSPACE_CONTRACT.zh-CN.md](references/WORKSPACE_CONTRACT.zh-CN.md)。
4. **Stage 3 — 核心语言运行时、Coding Agent CLIs 与统一指令资产挂载：**
   - 依托 Stage 1A 镜像安装用户级 Node.js（`~/.local` npm 前缀或 `nvm`）与 Python `uv`。
   - 将所选 Coding Agent CLIs 统一安装至 `~/.local/bin`：**Codex CLI**（`@openai/codex`）、**Claude Code**（`@anthropic-ai/claude-code`）、**Pi Coding Agent**（`@earendil-works/pi-coding-agent` + `pi-antigravity`）、**Antigravity CLI**（`agy`）、**OpenCode**（`opencode` + `@opencode/browse` 0.1.0+ 原生 Rust 真实浏览器桥接扩展）以及 **CodeBuddy Code**（`@tencent-ai/codebuddy-code`）。
   - 引导完成带外鉴权（OAuth 登录或将 API Key 录入 `.local-secrets/agents.env`）。
   - 将 `<WORKSPACE_ROOT>/skills` 中的权威全局指令与技能集单向软链接至 `~/.codex/AGENTS.md`、`~/.claude/CLAUDE.md`、`~/.pi/agent/AGENTS.md`、`~/.config/opencode/AGENTS.md`、`~/.gemini/AGENTS.md`、`~/.codebuddy/CODEBUDDY.md`、`~/.agents/skills` 与 `~/.claude/skills`。
5. **Stage 4 — 虚拟局域网穿透（`Tailscale`）或官方中继模式分流：**
   - **路径 A（首选 — Tailscale 虚拟局域网直连）：** 安装并登录 Tailscale（`tailscaled` / `tailscale up`），固定 UDP 监听端口辅助 NAT 打洞，并在进入 Stage 5 绑定 Paseo 前确认 `tailscale0` 已持有 `100.x.y.z` IPv4 地址。
   - **路径 B（免 Tailscale 兜底 — 官方中继服务）：** 当用户选择不安装 Tailscale 时，Paseo 严格只绑定 `127.0.0.1`，并开启加密官方中继（Official Relay）供移动端配对。
6. **Stage 5 — Paseo Daemon 服务化、强密码加固与手机端双模配对：**
   - 在 Stage 3 所有 Agent 二进制均已可在 `PATH` 解析的前提下，安装 `@getpaseo/cli`（`~/.local/bin/paseo`）。
   - 无回显采集用户设定的 Paseo 连接强密码，生成 `0600` 权限的 `~/.paseo/config.json`（显式写入 `127.0.0.1` 及路径 A 下的 `tailscale0` IP 与 `auth.password`），启动并纳管 `paseo` 常驻服务。
   - 引导手机端（iOS / Android）安装 Tailscale App 与 Paseo App：路径 A 下输入 `<TAILSCALE_IP>:6768` + 连接密码直连；路径 B 下通过官方中继配对地址 + 连接密码接入。
7. **Stage 6 — 本地 Ansible IaC 收敛固化、端到端总探针验收与向导自退场：**
   - 将本机发现的参数与开关写入 `<WORKSPACE_ROOT>/ops/inventory/development.ini` 与 `group_vars/all/main.yml`，并通过 `ansible-playbook --syntax-check`。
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

1. **运行时协议探针裁判：** `scripts/env_doctor_probe.sh`（或 `.ps1`）逐项实测工作区权限、国内镜像响应、代理分流 TLS 握手、Agent CLI 版本与 Provider 注册、Paseo 监听绑定（仅 `127.0.0.1` / `tailscale0`，零 `0.0.0.0` 暴露）、密码挑战拦截与 Ansible 语法。
2. **构件与零泄漏静态裁判（供维护者使用）：** `python3 scripts/verify_no_leaks.py` 与 `bash scripts/verify_bootstrap_artifacts.sh`，确保零本机隐私/密钥残留且全部脚本与模板 100% 通过语法检查。

## 按需渐进阅读参考

- 在跨 Linux、Windows 或 WSL2 规划与恢复初始化阶段时，读取 [references/BOOTSTRAP_DAG.zh-CN.md](references/BOOTSTRAP_DAG.zh-CN.md)。
- 在建立工作区目录、`.worktrees` 池或绿地项目骨架时，读取 [references/WORKSPACE_CONTRACT.zh-CN.md](references/WORKSPACE_CONTRACT.zh-CN.md)。
- 仅当某个阶段探针返回具体故障码时，按故障码读取 [references/TROUBLESHOOTING.zh-CN.md](references/TROUBLESHOOTING.zh-CN.md) 对应章节。
