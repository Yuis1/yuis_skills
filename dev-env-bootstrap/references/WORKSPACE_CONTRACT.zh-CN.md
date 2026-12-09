[English](WORKSPACE_CONTRACT.md) | [简体中文](WORKSPACE_CONTRACT.zh-CN.md)

# 工作区拓扑与工程启动目录契约

高效的多智能体编程环境依赖严格、可预测的文件系统契约。在 `~/Desktop`、`~/Downloads`、`/tmp` 或包含空格与非 ASCII 字符的路径下创建代码库，极易引发工具路径转义错误、孤儿工作树堆积、`require/` 与 `docs/` 双轨文档分叉以及凭据泄漏。

## 1. 工作站顶层工作区拓扑（`<WORKSPACE_ROOT>`）

将所有工程资产统一收敛在干净的顶层根目录下（Linux/macOS 为 `~/dev/<namespace>`，Windows 为 `D:\dev\<namespace>`），将主线代码检出、并行智能体瞬态工作树、个人 IaC 控制面与只读外部参考资料物理隔离：

```text
~/dev/
├── <namespace>/                        # Primary workspace root for owned projects (e.g. ~/dev/main)
│   ├── .worktrees/                     # Centralized ephemeral git worktree pool for parallel agent slices
│   │   └── <project>-<slice-slug>/     # 1 active writer per worktree; reclaimed via `git worktree remove` upon merge
│   ├── ops/                            # Personal Ansible IaC control plane (scaffolded from templates/ops-skeleton)
│   │   ├── .local-secrets/             # Mode 0700, gitignored local credential vault (*.env, *.key, *.example)
│   │   ├── ansible.cfg                 # Baseline Ansible config
│   │   ├── site.yml                    # Master convergence playbook (Stage 0 -> Stage 5)
│   │   ├── audit.yml                   # Read-only host verification playbook
│   │   ├── inventory/                  # Segregated development.ini and catalog.ini
│   │   ├── group_vars/all/main.yml     # Single Source of Truth (SSOT) variables
│   │   ├── host_vars/                  # Per-workstation overrides (Tailscale IP, ports, enabled agents)
│   │   ├── playbooks/                  # Focused playbooks (orca.yml, paseo_daemon.yml) with group_vars/host_vars symlinks
│   │   ├── roles/                      # Modular roles (common_safety, mirrors, proxy_client, coding_agents, orca_desktop, orca_server, paseo_daemon)
│   │   ├── templates/orca/             # Opt-in per-worktree Orca setup/archive templates (orca.yaml.example, worktreeinclude.example)
│   │   ├── scripts/                    # Domain-scoped wrappers (scripts/ansible/, scripts/checks/)
│   │   └── bootstrap/                  # Archived copy of dev-env-bootstrap after self-ejection
│   ├── skills/                         # Canonical checkout of shared Agent Skills and user-level AGENTS.md
│   └── <project-name>/                 # Clean mainline product repositories (kept on `main` for root integration)
└── refs/                               # Optional read-only reference namespace (isolated from mutable projects)
    ├── dev_docs/                       # Offline upstream framework docs & specifications
    └── repos/                          # Read-only third-party reference clones
```

### 全局工具链与二进制落位规范

- **用户级 CLI 二进制与桌面包装入口：** `~/.local/bin`（在交互式 Shell、`orca-server.service` 与可选 `paseo.service` systemd 单元的 `PATH` 中置于首位；统一存放 `orca-server-cli`、`orca-desktop-launch`、可选 `paseo`、`codex`、`claude`、`pi`、`agy`、`opencode`、`browse`、`codebuddy`、`uv`、`dcg`），配合用户可写的 `~/.local/opt/orca/orca-linux.AppImage`（`0755`，实现 Linux 桌面端免 `sudo` 自动更新）、供 Linux Antigravity 钥匙串账号读取的 `libsecret-tools`（`secret-tool`）以及用于 SQLite 设置收敛（`mobilePairingConnectionMode` 与 `activeRuntimeEnvironmentId`）的 `~/.local/libexec/orca-set-mobile-connection-mode.py`。Linux 桌面环境下保留 `/usr/bin/orca`（GNOME 屏幕阅读器）不被覆盖，桌面端经由 `~/.local/bin/orca-desktop-launch`（`orca-ide.desktop`）启动。
- **用户级 npm 前缀：** `~/.local`（`npm config set prefix ~/.local`），彻底告别 `sudo npm install -g` 带来的权限污染。
- **重型公用 SDK：** `/opt/<sdk>`（如 `/opt/flutter`、`/opt/nodejs`，赋予开发者用户组写权限）或 `~/.local/share/<sdk>`——严禁将 SDK 或持久化缓存放在 `/tmp` 下。
- **Orca 单权威数据隔离、隐私策略与全局精简技能：** 所有仓库/工作树（启用 `--external-worktree-visibility show`）与会话集中保存在权威 `orca-server` 状态目录 `~/.local/share/orca-server`（通过 `ORCA_USER_DATA_PATH` 隔离并保持 `0700`），桌面端 `~/.config/orca` 仅作为瘦客户端并保持 `0` 本地仓库与 `0` 本地会话（执行 `project setup-delete` / `project remove` 后等待 `3s` 防抖落盘再关闭回环服务端），并将本机（`<TAILSCALE_IPV4>:6867`）及对端 `orca-server` 配对至桌面端；注入 `ORCA_SERVE_APPIMAGE=~/.local/opt/orca/orca-linux.AppImage`，同时向桌面端与 `orca-server.service` 注入 fail-open 代理、`NODE_USE_ENV_PROXY=1` 及包含 `100.64.0.0/10`/`.ts.net`/内部 Git 域名的 `NO_PROXY`；强制开启 `ORCA_TELEMETRY_DISABLED=1` 与 `DO_NOT_TRACK=1`（允许按需登录官方 Orca 账号），将 `mobilePairingConnectionMode` 收敛为 `local-only`（`mobilePairingCustomAddress` 保持 `null`），并通过 `orca_desktop_default_runtime_environment_name`（`--default-environment-name`）固定 `activeRuntimeEnvironmentId`（规避 UI 无法隐藏 `Local Linux`）。导入外部历史对话时经由 E2EE WebSocket 在 `e2ee_auth` 声明包含 `agentSession.create.message.v1` 的 `clientCapabilities` 以 `atRest`（`runtimeFence == 1`）方式安全接入，避免 Fence-1 `agent_session_provider_handle_invalid` 报错，并跳过 `transcriptImport: null` 提供方（`codebuddy`）。手机须直接在各无头 `orca-server` 执行 `orca-server-cli pair --mobile --address <TAILSCALE_IPV4>` 配对（严禁配对至桌面端 `~/.config/orca` 或经 `pairing.delegatedMobileDevice.createOffer` 提权），确保桌面端保持 `0` 个活跃 `pairingReach == "network"` 设备（杜绝 `0.0.0.0:6768` 放宽监听、`mobile.desktop-relay.v1` + `pairing.delegatedMobileDevice.sync` 写入 `parentDeviceId` 造成主机嵌套，及 `forkedFrom` 随 `revokeDevicesNow` 级联失效）。通过 `skills install` 原样全局精简安装 5 项核心官方内置技能（含内置浏览器驱动且无需另装浏览器的 `orca-cli`，以及 `orca-computer-use`、`orchestration`、`orca-emulator`、`orca-emulator-android`），其余 Jira/Linear/VM/插件技能保持不装；`ops/templates/orca/orca.yaml.example` 保留作可选工作树初始化与归档钩子模板。

## 2. 绿地工程启动目录契约

在启动新工程项目时（通过 `scripts/init-project-skeleton.sh`），从第 0 次提交起强制执行这套正交目录契约。

契约彻底摒弃了早年将系统架构、开发计划和任务看板混塞进 `0_product/`，或让 `require/` 与 `docs/` 双轨并存的历史反模式，将人机共读知识库正交切分为三大顶层生命周期分区（`0_product/`、`1_dev/`、`2_operation/`），并与代码契约和验证入口严格对齐：

```text
<project-name>/
├── README.md                           # Project positioning, live service map, quickstart & 2-hop index
├── AGENTS.md                           # Agent boundaries, authoritative write owners & quality-check entrypoints
├── DIRECTORY_CONVENTIONS.md            # Authoritative directory ownership, 4-state doc headers & archive rules
├── BACKLOG.md                          # Deferred <0.01% edge cases & post-MVP items (protects happy-path delivery)
├── .gitignore                          # Excludes .local-secrets/, .env*, dist/, build/, test-results/, node_modules/
├── .local-secrets/                     # Mode 0700 project-local test/dev secrets & port leases (with *.example)
│
├── 0_product/                          # [WHY & WHAT] Product strategy, research, PRD & UX definition
│   ├── README.md                       # "What do I want to know?" product index (<= 2 hops to any answer)
│   ├── 00_strategy/                    # First principles, positioning, target personas, pricing & stage roadmap
│   ├── 01_research/                    # User interviews (user-research/), competitor matrices (competitors/), literature
│   ├── 02_prd/
│   │   ├── platform/                   # Cross-stage canonical product capability & business rule baseline
│   │   └── releases/                   # Release-scoped requirements & acceptance goals (links to platform/ baseline)
│   ├── 03_design/
│   │   ├── ia/                         # Global information architecture, navigation maps & business state machines
│   │   ├── ui_ux/                      # Visual design system (DESIGN.md), interaction rules & component tokens
│   │   └── prototypes/                 # Interactive HTML/Hi-Fi/Lo-Fi prototypes
│   ├── 04_content/                     # In-product copy rules, presentation formulas & terminology dictionary
│   ├── 05_go_to_market/                # Launch strategy, cold-start playbook & sanitized readiness evidence
│   └── archive/                        # Superseded product docs (moved via git mv; indexed by archive/README.md)
│
├── 1_dev/                              # [HOW TO BUILD & VERIFY] Architecture, plans, task specs & collaboration
│   ├── README.md                       # Engineering governance & active delivery index
│   ├── 00_system_architecture/         # Mainline architecture, domain models, persistence & quality gate rules
│   │   ├── decisions/                  # Architecture Decision Records (ADR-0001-<topic>.md)
│   │   ├── diagrams/                   # Mermaid sources & generated SVG architecture diagrams
│   │   └── context/                    # Canonical domain glossary & bounded-context map (CONTEXT.md)
│   ├── 01_plans/                       # Milestone implementation order, vertical slice DAGs & test/acceptance plans
│   ├── 02_specs/                       # Single-file state-machine task specs (1 task = 1 stable ID, moved via git mv)
│   │   ├── 00_backlog/                 # Uncommitted candidate specs
│   │   ├── 01_todo/                    # Scope & acceptance criteria locked, ready for dispatch
│   │   ├── 02_doing/                   # Actively in progress (bound to a single worktree writer)
│   │   ├── 03_testing/                 # Awaiting or undergoing independent verification
│   │   ├── 04_done/                    # Verified & merged (retains timestamped acceptance receipt)
│   │   ├── 99_failed/                  # Terminated tasks with recorded failure cause
│   │   └── template/                   # Canonical task spec template (SPEC-0000-template.md)
│   ├── 03_collaboration/               # Cross-session human & multi-agent continuity (no per-turn handoff dumps)
│   │   ├── PROJECT_SEED.md             # In-place updated current state, core principles, active decisions & tasks
│   │   └── PROJECT_TIMELINE.md         # Append-only chronological log of milestone shifts & rationale
│   ├── 04_verification/
│   │   ├── evidence/                   # Frozen release/slice verification manifests & user rehearsal cases
│   │   └── pitfalls/                   # Engineering & debugging postmortems (YYYY-MM-DD-<slug>.md)
│   └── archive/                        # Superseded engineering plans & old architecture snapshots
│
├── 2_operation/                        # [HOW TO OPERATE] Brand, channel content, compliance & live runbooks
│   ├── README.md                       # Operations & release delivery index
│   ├── 01_branding/logo/               # Brand guidelines & licensed logo source files with provenance
│   ├── 02_content/                     # External channel articles, blog posts & campaign copy
│   ├── 03_media_assets/                # Licensed operational images, audio/video & attribution notes
│   ├── 04_legal_admin/                 # Repository-safe legal templates, filings & compliance redlines
│   ├── 05_analytics/
│   │   ├── feedback/                   # Anonymized user feedback & resolution ledger
│   │   └── monthly/                    # Monthly operational & cost reconciliation reviews
│   └── 06_runbooks/                    # Launch checklists, backup/restore drills & third-party integration ops
│
├── packages/
│   └── contracts/                      # Contract-First Lock SSOT (JSON Schema, OpenAPI, Protobuf, test vectors)
├── apps/                               # User-facing applications consuming packages/contracts (created on real use)
│   ├── web/                            # Web client application
│   └── mobile/                         # Mobile client application
├── services/                           # Independently deployable backend runtime units (1 authoritative writer/fact)
│   ├── core/                           # Core transactional domain service & database migrations
│   └── agent-runtime/                  # Stateless AI/agent orchestration service (never writes core DB tables directly)
├── deploy/                             # Clean-room & production compose/systemd/env.example definitions
├── dev/
│   └── tests/                          # Single-command unmocked E2E & isomorphic preflight entrypoints
└── scripts/
    ├── checks/                         # Static architecture, contract, doc-link & directory guardrails
    ├── ports/                          # Dynamic ephemeral port lease helpers for multi-agent sandboxes
    └── local/                          # Clean-room stack lifecycle launcher (dynamic ports, setsid process groups)
```

## 3. 分区职责与权威边界矩阵

| 分区 | 回答的核心问题 | 权威承载内容 | 明确禁止混入 |
| --- | --- | --- | --- |
| `0_product/` | 为什么做、做什么、对用户承诺什么交互与体验？ | 产品战略、用户/竞品/文献研究、平台与分期 PRD、IA/UI 设计规范与原型、产品内文案语义、GTM 策略 | 系统代码架构细节、单任务执行进度、运维手册、外部渠道宣发软文 |
| `1_dev/` | 系统如何设计、如何拆解切片、如何协同、如何验证交付？ | 系统主线架构、ADR 决策记录、领域术语表、研发计划、`02_specs/` 任务状态机、`PROJECT_SEED.md`、踩坑复盘 | 未经对齐擅自变更的产品范围承诺、线上真实用户隐私数据、明文凭据 |
| `2_operation/` | 产品如何建立品牌、合规备案、对外宣发与持续运营？ | 品牌标志源文件、外部渠道投放稿件、法务合规模板、脱敏反馈与月度成本对账、生产上线与备份恢复手册 | 产品内系统文案与题库规则（属 `0_product/04_content/`）、机器接口 Schema（属 `packages/contracts/`） |
| `packages/contracts/` | 跨客户端、服务端与智能体的机器契约是什么？ | 版本化 JSON Schema、OpenAPI、Protobuf、标准基础类型与黄金测试向量 | 具体业务逻辑实现、强绑定框架的 UI 组件、大杂烩 `utils` 工具包 |
| `apps/` 与 `services/` | 可执行运行时代码与单元测试落放在哪里？ | 面向用户的客户端壳（`apps/*`）与独立部署的后端服务（`services/*`），单元测试就近存放 | 仅在架构图上出现但并未独立部署的空壳服务目录、绕过服务边界共享的 ORM 模型 |

## 4. 多智能体协同七大目录治理铁律

1. **三分区正交解耦与彻底消灭双轨目录：**
   - 将 `0_product/`（做什么与为什么做）、`1_dev/`（如何构建与验证）与 `2_operation/`（如何持续运营）在顶层彻底分离。严禁在根目录重新引入 `require/` 或 `docs/` 等历史双轨目录，也严禁在子目录内重复嵌套第二套 `L1-L4` 分类。
2. **单一权威与两跳可达（Two-Hop Reachability）：**
   - 每个主题、数字口径或接口契约只保留一处权威文件，其余文档仅做摘要并通过相对路径 Markdown 链接引用，严禁复制动态状态表。从根 `README.md` 出发，最多两跳必须能直达任何问题的权威文档。
3. **文档四态显式元信息标注：**
   - `0_product/`、`1_dev/` 与 `2_operation/` 下的每份文档均须在标题下方声明四态元信息：
     ```markdown
     > Status: Active · Owner: <Role> · Last Verified: YYYY-MM-DD
     ```
   - 状态严格限定为 `Active`（`现行`）、`Historical`（`历史`）、`Proposal`（`提案`）或 `Evidence`（`证据`）。严禁将尚未实施的 `Proposal` 写成已部署的 `Active` 事实。
4. **单文件移动式任务状态机（`1_dev/02_specs/`）：**
   - 单项研发任务只建一份具有稳定 ID 的规格文件（如 `SPEC-0001-user-onboarding.md`）。当状态流转（`00_backlog/` → `01_todo/` → `02_doing/` → `03_testing/` → `04_done/` 或 `99_failed/`）时，通过 `git mv` **移动同一文件**并追加验收证据回执，严禁跨目录复制多份文件或堆砌形式主义关闭单。
5. **项目种子就地交接（`1_dev/03_collaboration/`）：**
   - 跨会话协作状态、核心原则、架构决定与待办统一在 `1_dev/03_collaboration/PROJECT_SEED.md` 中**就地更新**，方向演进历史仅在 `PROJECT_TIMELINE.md` 文末追加；严禁每轮对话新建一份交接文档。
6. **就近归档原则（`archive/README.md`）：**
   - 严禁建立全局大杂烩废纸篓目录。被替代的历史文档一律通过 `git mv` 移入所属分区的 `archive/` 子目录，并在该 `archive/README.md` 中登记原路径、被替代原因及现行权威文档指针。
7. **契约先行锁定与按需创建代码目录：**
   - 在向 `../.worktrees/<project>-<slice>` 派发并行前端（`apps/*`）与后端（`services/*`）任务前，必须先行冻结 `packages/contracts/`。仅在实际引入独立部署单元时才创建对应的 `apps/<name>` 或 `services/<name>` 目录，拒绝预先铺设空洞的透传层。
