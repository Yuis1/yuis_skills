# Project Directory Conventions and Unified Information Architecture

> Status: Active · Owner: Architecture Governance · Last Verified: 2026-11-27

Each topic has a single authoritative file; other documents summarize and link via relative paths rather than duplicating facts, schemas, or progress states.

## 1. Root Layout

- `README.md`: Project positioning, live service map, quickstart, and two-hop reachability index.
- `AGENTS.md`: Project-specific agent boundaries, authoritative write owners, and quality-check entrypoints.
- `DIRECTORY_CONVENTIONS.md`: Directory responsibilities, document metadata contract, and archival rules.
- `BACKLOG.md`: Deferred `<0.01%` corner cases and post-MVP items (protecting Happy-Path Primacy).
- `.local-secrets/`: Mode `0700` local development credentials and port lease receipts (git-ignored, with tracked `*.example` templates).
- `0_product/`: Why we build the product, what it does, and what experience it promises users.
- `1_dev/`: How the system is architected, planned, specified, coordinated, and verified.
- `2_operation/`: Brand assets, external channel copy, compliance filings, and live production runbooks.
- `packages/`, `apps/`, `services/`, `deploy/`, `dev/tests/`, and `scripts/`: Machine contracts, deployable runtimes, and verification gates.

## 2. Product Partition (`0_product/`)

- `00_strategy/`: First principles, product positioning, target users, business model, and stage priorities.
- `01_research/`: User interviews (`user-research/`), competitor research (`competitors/`), and domain literature.
- `02_prd/platform/`: Cross-stage canonical product capability and business rule baseline.
- `02_prd/releases/`: Release-specific scope, priority, and acceptance goals referencing the `platform/` baseline.
- `03_design/ia/`, `ui_ux/`, `prototypes/`: Information architecture, visual design system (`DESIGN.md`), and interactive prototypes.
- `04_content/`: In-product copywriting rules, presentation formulas, and terminology dictionary.
- `05_go_to_market/`: Launch strategy, cold-start playbook, and sanitized readiness evidence (`evidence/`).
- `archive/`: Superseded product documents moved via `git mv`, indexed by `archive/README.md`.

## 3. Engineering & Delivery Partition (`1_dev/`)

- `00_system_architecture/`: Mainline architecture, domain models, persistence/recovery, and quality gates; `decisions/` stores `ADR-0001-<topic>.md` records; `diagrams/` stores Mermaid/SVG diagrams; `context/` stores the canonical domain glossary (`CONTEXT.md`).
- `01_plans/`: Milestone implementation order, vertical slice dependencies, and test/acceptance plans.
- `02_specs/`: Single-task delivery specifications linked to product requirements. One task has one stable file ID (`SPEC-0001-<slug>.md`). Move the file via `git mv` across state folders as work progresses:
  - `00_backlog/`: Uncommitted candidate tasks
  - `01_todo/`: Scope and acceptance criteria locked
  - `02_doing/`: Actively in progress (at most 1 worktree writer)
  - `03_testing/`: Awaiting or undergoing independent verification
  - `04_done/`: Verified and merged (retains acceptance evidence receipt)
  - `99_failed/`: Terminated with recorded root cause
  - `template/`: Canonical specification template (`SPEC-0000-template.md`)
- `03_collaboration/`: Cross-session coordination. `PROJECT_SEED.md` maintains current project state, principles, decisions, and active tasks in place; `PROJECT_TIMELINE.md` records major direction changes in append-only order. Never create per-turn handoff dump files.
- `04_verification/`: Frozen verification evidence indexes (`evidence/`) and engineering debugging postmortems (`pitfalls/`).
- `archive/`: Superseded engineering plans and architecture drafts moved via `git mv`, indexed by `archive/README.md`.

## 4. Operations Partition (`2_operation/`)

- `01_branding/logo/`: Brand guidelines and licensed logo source files with provenance records.
- `02_content/`: External channel articles, blog posts, and campaign copy.
- `03_media_assets/`: Licensed operational images, audio/video assets, and attribution notes.
- `04_legal_admin/`: Repository-safe legal templates, compliance filings, and administrative workflows.
- `05_analytics/feedback/`: Anonymized user feedback and resolution records; `monthly/`: monthly operational and cost reviews.
- `06_runbooks/`: Production launch readiness checklists, backup/restore drill logs, and third-party integration runbooks.

## 5. Governance & Maintenance Rules

1. **Zero Dual-Track Directories:** Never introduce root `require/` or `docs/` directories alongside `0_product/`, `1_dev/`, and `2_operation/`.
2. **Four-State Document Header:** Every active document starts with `> Status: Active | Historical | Proposal | Evidence · Owner: <Role> · Last Verified: YYYY-MM-DD`. Never disguise a `Proposal` as an `Active` deployed fact.
3. **Local Archive Principle:** Superseded documents move via `git mv` into the nearest partition's `archive/` folder with an updated `archive/README.md` pointing to the active replacement.
4. **On-Demand Code Directories:** Create new `apps/<name>` or `services/<name>` directories only when an independently deployable runtime unit is introduced. Keep `.gitkeep` in empty structural directories until real files are committed.
