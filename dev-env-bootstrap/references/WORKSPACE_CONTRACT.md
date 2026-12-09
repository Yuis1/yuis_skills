[English](WORKSPACE_CONTRACT.md) | [简体中文](WORKSPACE_CONTRACT.zh-CN.md)

# Workspace Topology and Project Directory Contract

A high-leverage multi-agent coding environment requires a strict, predictable filesystem contract. Creating repositories inside `~/Desktop`, `~/Downloads`, `/tmp`, or paths containing spaces and non-ASCII characters causes tool path-escaping bugs, orphan worktrees, duplicated documentation tracks, and leaked credentials.

## 1. Workstation Workspace Topology (`<WORKSPACE_ROOT>`)

Standardize all engineering assets under one clean root (`~/dev/<namespace>` on Linux/macOS, or `D:\dev\<namespace>` on Windows), separating mutable product checkouts from ephemeral agent worktrees, the personal IaC control plane, and read-only reference corpora:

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

### Global Toolchain and Binary Locations

- **User CLI Binaries & Desktop Wrapper:** `~/.local/bin` (placed first on `PATH` for interactive shells, `orca-server.service`, and optional `paseo.service`; holds `orca-server-cli`, `orca-desktop-launch`, optional `paseo`, `codex`, `claude`, `pi`, `agy`, `opencode`, `browse`, `codebuddy`, `uv`, `dcg`), alongside user-writable `~/.local/opt/orca/orca-linux.AppImage` (`0755`) for rootless zero-`sudo` Linux Desktop auto-updates, `libsecret-tools` (`secret-tool`) for Linux Antigravity keyring lookups, and `~/.local/libexec/orca-set-mobile-connection-mode.py` for SQLite settings convergence (`mobilePairingConnectionMode` + `activeRuntimeEnvironmentId`). On Linux desktops, leave `/usr/bin/orca` (GNOME screen reader) untouched and launch Orca Desktop via `~/.local/bin/orca-desktop-launch` (`orca-ide.desktop`).
- **User npm Prefix:** `~/.local` (`npm config set prefix ~/.local`), avoiding `sudo npm install -g` permission pollution.
- **Shared Heavy SDKs:** `/opt/<sdk>` (such as `/opt/flutter`, `/opt/nodejs` owned by the developer group) or `~/.local/share/<sdk>`—never place SDKs or persistent caches inside `/tmp`.
- **Orca Single-Authoritative Isolation, Telemetry & Curated Global Skills:** Keep all repos/worktrees (`--external-worktree-visibility show`) and sessions in authoritative `orca-server` state `~/.local/share/orca-server` (`0700` via `ORCA_USER_DATA_PATH`) while running Desktop (`~/.config/orca`) as a pure thin client with `0` local repos/chats (wait `3s` debounce after `project setup-delete` / `project remove` before stopping loopback serve), pair local (`<TAILSCALE_IPV4>:6867`) and peer `orca-server` hosts, wire `ORCA_SERVE_APPIMAGE=~/.local/opt/orca/orca-linux.AppImage`, inject fail-open proxy + `NODE_USE_ENV_PROXY=1` + `NO_PROXY` (`100.64.0.0/10`, `.ts.net`, internal Git domains) into both Desktop and `orca-server.service`, hard-block telemetry (`ORCA_TELEMETRY_DISABLED=1`, `DO_NOT_TRACK=1`) while allowing optional official Orca account sign-in, and converge `mobilePairingConnectionMode` to `local-only` (`mobilePairingCustomAddress` `null`) plus `activeRuntimeEnvironmentId` via `orca_desktop_default_runtime_environment_name` (`--default-environment-name`) since `Local Linux` cannot be hidden in Desktop UI. Adopt external histories over E2EE WebSocket (`e2ee_auth` declaring `clientCapabilities` including `agentSession.create.message.v1`) so sessions import `atRest` (`runtimeFence == 1`) without Fence-1 `agent_session_provider_handle_invalid` errors, skipping `transcriptImport: null` providers (`codebuddy`). Pair mobile directly via `orca-server-cli pair --mobile --address <TAILSCALE_IPV4>` to each headless `orca-server` (never to Desktop `~/.config/orca` and never via `pairing.delegatedMobileDevice.createOffer`), ensuring Desktop keeps `0` active `pairingReach == "network"` devices (avoiding `0.0.0.0:6768` widening, `mobile.desktop-relay.v1` + `pairing.delegatedMobileDevice.sync` `parentDeviceId` host nesting, and `forkedFrom` cascade revocation via `revokeDevicesNow`). Globally install the 5 curated official bundled skills verbatim via `skills install` (`orca-cli` covering CLI + embedded browser with no separate browser installer needed, `orca-computer-use`, `orchestration`, `orca-emulator`, `orca-emulator-android`) while leaving unrelated Jira/Linear/VM/plugin skills uninstalled; keep `ops/templates/orca/orca.yaml.example` for optional worktree setup/archive hooks.

## 2. Canonical Green-Field Project Directory Contract

When starting a new engineering project (via `scripts/init-project-skeleton.sh`), enforce this orthogonal directory contract from commit zero.

Rather than mixing engineering plans, task boards, and code architecture inside `0_product/`—or maintaining conflicting `require/` and `docs/` dual-track folders—the contract separates human-machine co-reading documents into three top-level lifecycle partitions (`0_product/`, `1_dev/`, `2_operation/`) alongside strict code and verification boundaries:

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

## 3. Partition Ownership and Boundary Matrix

| Partition | Question It Answers | Authoritative Contents | Explicitly Excluded |
| --- | --- | --- | --- |
| `0_product/` | Why are we building this, what does it do, and what do we promise users? | Strategy, research evidence, platform/release PRDs, IA/UI design specs, in-product copy rules, GTM plans | Code architecture internals, task progress states, live ops runbooks, external marketing copy |
| `1_dev/` | How is the system structured, sliced, built, coordinated, and verified? | System architecture, ADRs, domain glossary, implementation plans, `02_specs/` task state machine, `PROJECT_SEED.md`, pitfalls | Unapproved product scope changes, raw production data, live credentials |
| `2_operation/` | How is the product branded, legally governed, promoted, and operated in production? | Brand assets, external channel copy, legal/compliance templates, user feedback, cost reconciliation, production runbooks | In-product UI copy rules (`0_product/04_content/`), code schemas (`packages/contracts/`) |
| `packages/contracts/` | What are the machine-enforced interfaces across clients, services, and agents? | Versioned JSON Schema, OpenAPI, Protobuf, canonical types, and golden test vectors | Business logic implementations, framework-specific UI components, ad-hoc `utils` |
| `apps/` & `services/` | Where does executable runtime code live? | Deployable client shells (`apps/*`) and backend runtime services (`services/*`) with co-located unit tests | Empty speculative service folders for diagram boxes that are not independently deployed |

## 4. Seven Core Directory Governance Rules

1. **Orthogonal Three-Partition Tree & Zero Dual-Track Folders:**
   - Separate `0_product/` (*What & Why*), `1_dev/` (*How to Build & Verify*), and `2_operation/` (*How to Operate*). Never introduce root `require/` or `docs/` folders alongside them, and never nest a duplicate `L1-L4` hierarchy inside a sub-folder.
2. **Single Authority & Two-Hop Reachability:**
   - Every fact, rule, or schema has one authoritative file. Other documents summarize and link via relative Markdown paths without copying volatile numbers or status tables. Any authoritative document must be reachable within two hops from root `README.md`.
3. **Four-State Document Metadata Header:**
   - Every active document in `0_product/`, `1_dev/`, and `2_operation/` declares its state immediately below the title:
     ```markdown
     > Status: Active · Owner: <Role> · Last Verified: YYYY-MM-DD
     ```
   - Allowed states are strictly `Active` (`现行`), `Historical` (`历史`), `Proposal` (`提案`), or `Evidence` (`证据`). Never present an unimplemented `Proposal` as an `Active` deployed fact.
4. **Single-File Movement Task State Machine (`1_dev/02_specs/`):**
   - Each development task has a single specification file with a stable ID (e.g., `SPEC-0001-user-onboarding.md`). When status changes (`00_backlog/` → `01_todo/` → `02_doing/` → `03_testing/` → `04_done/` or `99_failed/`), move the same file via `git mv` and append the verification receipt—never duplicate files across folders or accumulate ceremonial closeout manifests.
5. **In-Place Collaboration Seed (`1_dev/03_collaboration/`):**
   - Maintain current project state, principles, active decisions, and session handoffs in place inside `1_dev/03_collaboration/PROJECT_SEED.md`, and append major direction changes to `PROJECT_TIMELINE.md`. Never create a new handoff file per conversation turn.
6. **Local Archive Principle (`archive/README.md`):**
   - Never create a global root trash folder. Move superseded documents via `git mv` into the nearest partition's `archive/` directory, and document the original path, superseding reason, and pointer to the active replacement in that partition's `archive/README.md`.
7. **Contract-First Lock & On-Demand Code Directories:**
   - Lock shared schemas in `packages/contracts/` before dispatching parallel `apps/*` and `services/*` workers in `../.worktrees/<project>-<slice>`. Create new `apps/<name>` or `services/<name>` directories only when an independently deployable runtime unit is actually introduced.
