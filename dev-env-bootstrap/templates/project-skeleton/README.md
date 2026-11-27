# Project Overview

Initialized with the canonical multi-agent project directory contract (`dev-env-bootstrap`).

## Two-Hop Navigation Index

- **Directory & Governance Rules:** [`DIRECTORY_CONVENTIONS.md`](DIRECTORY_CONVENTIONS.md) · [`AGENTS.md`](AGENTS.md) · [`BACKLOG.md`](BACKLOG.md)
- **Product Strategy, PRD & Design (`0_product/`):** [`0_product/README.md`](0_product/README.md)
- **System Architecture, Specs & Session Seed (`1_dev/`):** [`1_dev/README.md`](1_dev/README.md) · [`1_dev/03_collaboration/PROJECT_SEED.md`](1_dev/03_collaboration/PROJECT_SEED.md)
- **Brand, Compliance & Live Runbooks (`2_operation/`):** [`2_operation/README.md`](2_operation/README.md)
- **Machine Contracts (`packages/contracts/`):** [`packages/contracts/README.md`](packages/contracts/README.md)

## Quickstart & Verification Gates

```bash
# 1. Verify project directory contract and secret boundaries:
bash scripts/checks/check_project_contract.sh

# 2. Run the single-command clean-room E2E suite:
CI=true bash dev/tests/run_happy_path_e2e.sh
```
