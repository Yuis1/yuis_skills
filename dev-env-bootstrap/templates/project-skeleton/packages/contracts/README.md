# Contract-First Lock (`packages/contracts/`)

All cross-component API, event, and state-machine schemas live here as the Single Source of Truth (`Schema-as-Spec`).
Only the designated Contract Owner modifies these files; `apps/*` and `services/*` workers build against frozen contracts.
