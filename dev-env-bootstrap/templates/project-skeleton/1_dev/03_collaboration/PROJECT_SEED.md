# Project Seed (In-Place Session Handoff & Active State)

> Status: Active · Owner: Root Coordinator · Last Verified: 2026-11-27

Update this file **in place** across human and multi-agent sessions. Never create per-turn handoff files; append historical direction shifts to [`PROJECT_TIMELINE.md`](PROJECT_TIMELINE.md).

## 1. Current Milestone & Active Focus

- **Current Phase:** Green-field bootstrap
- **Active Specs (`1_dev/02_specs/02_doing/`):** None
- **Active Worktrees (`../.worktrees/`):** None

## 2. Core Architectural Decisions & Principles

- Enforce Green-Field Schema Collapse until first production user launch.
- Lock shared schemas in `packages/contracts/` before parallel slice dispatch.

## 3. Next Concrete Actions

1. Draft initial product baseline in `0_product/00_strategy/` and `0_product/02_prd/platform/`.
2. Lock domain entity schemas in `packages/contracts/` and record mainline architecture in `1_dev/00_system_architecture/`.
