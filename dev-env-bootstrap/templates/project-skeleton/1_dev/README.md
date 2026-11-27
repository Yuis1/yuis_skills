# Engineering Architecture, Plans, Task Specs & Verification (`1_dev/`)

> Status: Active · Owner: Architecture & Engineering Lead · Last Verified: 2026-11-27

Dedicated engineering and delivery control tree, separated from product definition (`../0_product/`) and live operations (`../2_operation/`):

- `00_system_architecture/`: Mainline architecture, domain models, persistence/recovery, and quality gates.
  - `decisions/`: Architecture Decision Records (`ADR-0001-<topic>.md`).
  - `diagrams/`: Mermaid sources and generated SVG diagram index.
  - `context/`: Canonical domain glossary and bounded-context definitions (`CONTEXT.md`).
- `01_plans/`: Milestone development plans, vertical slice dependencies, and test/acceptance plans.
- `02_specs/`: Single-file state-machine task specifications (`00_backlog/`, `01_todo/`, `02_doing/`, `03_testing/`, `04_done/`, `99_failed/`, `template/`). Move task files via `git mv` when status changes.
- `03_collaboration/`: In-place session handoff (`PROJECT_SEED.md`) and append-only milestone log (`PROJECT_TIMELINE.md`).
- `04_verification/`: Frozen verification evidence (`evidence/`) and debugging postmortems (`pitfalls/`).
- `archive/`: Superseded engineering plans and old architecture drafts moved via `git mv`.
