# Project Architecture and Multi-Agent Contract

## 1. Directory and Ownership Boundaries

| Directory | Authoritative Responsibility | Write Boundary |
| --- | --- | --- |
| `0_product/` | Product strategy (`00_strategy/`), research (`01_research/`), platform & release PRDs (`02_prd/`), IA/UI/prototypes (`03_design/`), in-product copy (`04_content/`), and GTM (`05_go_to_market/`) | Product Owner |
| `1_dev/` | System architecture & ADRs (`00_system_architecture/`), implementation plans (`01_plans/`), single-file task state machine (`02_specs/`), session seed (`03_collaboration/`), and verification/pitfalls (`04_verification/`) | Architecture & Engineering Lead |
| `2_operation/` | Brand assets (`01_branding/`), channel copy (`02_content/`), media (`03_media_assets/`), legal (`04_legal_admin/`), analytics (`05_analytics/`), and live runbooks (`06_runbooks/`) | Operations Owner |
| `packages/contracts/` | Contract-First Lock SSOT (JSON Schema, OpenAPI, Protobuf, golden verifiers) | Contract Owner (locked before parallel work) |
| `apps/web/` | Web client application consuming `packages/contracts/` | Web Domain Lead / Leaf Workers |
| `apps/mobile/` | Mobile client application consuming `packages/contracts/` | Mobile Domain Lead / Leaf Workers |
| `services/core/` | Core transactional domain and authoritative persistence writer | Core Domain Lead / Leaf Workers |
| `services/agent-runtime/` | Stateless AI/agent orchestration workers (never writes core DB tables directly) | AI Runtime Lead / Leaf Workers |
| `deploy/` | Local clean-room and production container definitions (production strips `devseed`) | Infrastructure Owner |
| `dev/tests/` | Single-command unmocked E2E and isomorphic preflight suites | Shared Verification Gate |

## 2. Non-Negotiable Engineering Invariants

- **Orthogonal Three-Partition Co-Reading (`0_product/`, `1_dev/`, `2_operation/`):** Follow [`DIRECTORY_CONVENTIONS.md`](DIRECTORY_CONVENTIONS.md). Never create root `require/` or `docs/` folders, never spawn per-turn handoff dumps outside `1_dev/03_collaboration/PROJECT_SEED.md`, and move task files in `1_dev/02_specs/` via `git mv` rather than duplicating them.
- **Green-Field Schema Collapse:** Before production launch (0 real users), never accumulate v1/v2/v3 compatibility shims or legacy migration matrices; update canonical schemas and seed fixtures in place.
- **Contract-First Lock:** Lock shared API/event schemas in `packages/contracts/` before dispatching parallel client and server slices.
- **Centralized Ephemeral Worktrees:** Place parallel git worktrees in `../.worktrees/<project>-<slice>` and delete them immediately after merging into `main`.
- **Single-Command E2E Primacy & Real-User Continuity:** Feature completion requires `bash dev/tests/run_happy_path_e2e.sh` passing an unmocked end-to-end journey on dynamic ports under `setsid`, exercising real pointer clicks, keyboard entry, continuous browser lifecycle events (`visibilitychange` / `focus`), and stepwise visual inspection without locking volatile surface copy into brittle assertions.
