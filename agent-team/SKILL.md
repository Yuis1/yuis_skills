---
name: agent-team
description: Coordinate parallel agents, two-tier domain leads, bounded task contracts, cognitive model assignments, worktree isolation, and session handoffs. Use for concurrent workstreams, model delegation, or multi-angle reviews.
---

[English](SKILL.md) | [简体中文](SKILL.zh-CN.md)

# Organizing Parallel Work

## Decide Whether to Delegate

- Delegate only independent, cross-boundary workstreams (3+ modules) whose payoff exceeds coordination cost; keep single-file edits, localized fixes, and routine planning in one session.
- Root-only delegation is default. Hierarchical delegation needs explicit authorization, caps at depth 2 (Root → Domain Leads → Leaf Workers), and forbids recursive leaf spawning.
- Separate Control Plane (contract locking, slicing, black-box acceptance, asset retirement) from Data Plane (leaf edits, decentralized scratch ports/envs, internal harness fixes).
- Enforce an Anti-Bureaucracy Ratchet: meta-work only de-risks delivery (zero persistent closeout manifests or ceremonial files). If consecutive commits—or more than two review rounds / 45+ minutes with zero product commits—stall on harness, documentation, or review loops instead of advancing product behavior, halt the loop, exercise controller adjudication, and collapse to a direct runner.

## Two-Tier Orchestration

1. **Root Orchestrator (Tier 1):** Locks shared schemas, partitions 2–4 domains, appoints Domain Leads, and adjudicates milestone merges; never writes leaf code or inspects raw leaf logs.
2. **Domain Leads (Tier 2):** Own one domain, slice goals into 3–6 single-transaction contracts bound to single-command E2E, supervise 3–6 direct leaves, and run domain gates without mutating shared schemas unilaterally.
3. **Leaf Workers (Tier 3):** Execute one bounded contract in a dedicated worktree with full local autonomy; zero recursive delegation.
4. **Advisory Hotline:** Consult a read-only advisor for invariant checks (non-blocking) or deep concurrency and protocol deadlocks; tactical leads retain full control.
5. **Cascading Digest & Worktree Lifecycle:** Leaves report structured manifests (`git diff --stat`, commands, exit codes, summary) to Leads; Leads report milestone digests to Root. Delete leaf worktrees/branches on domain merge; tag and retire domain worktrees on mainline merge.
6. **Circuit Breakers:** Halt and re-adjudicate when two consecutive leaf attempts fail or oscillate, or before a slice or milestone enters a third automated review round; keep planning and specification milestones to at most one read-only architecture check instead of multi-round blocking coding-model reviews. Reboot into a clean-room session on context poisoning rather than compounding errors.

## Bind Workers by Task Contract

- State goal, inputs/candidate refs, read/write bounds, acceptance checks, escalation limits, and retirement plan. Workers close internal repairs, tests, and harness fixes autonomously; milestone completion requires a single reproducible unmocked E2E command.
- Keep tracking strictly in 4 states (`TODO`, `IN_PROGRESS`, `DONE`, `BLOCKED`)—no intermediate ceremony states.
- Apply stub-decoupled delivery when uncalibrated models or third-party credentials block happy-path integration: freeze the schema and inject a deterministic rule stub.
- Use the active runtime's delegation and read-only advisor tools directly (`orca`, `paseo`, Codex native delegation, or CLI; e.g., Orca `orchestration` or Paseo `/skill:paseo-advisor`). Assign concrete methodologies and evidence standards rather than role-play.
- Escalate to parent only on critical side effects:
  - public API or protocol changes outside the contract;
  - unauthorized network endpoints, cross-domain credentials, or elevated privileges;
  - irreversible persistence migrations or destructive overwrites;
  - `dcg` or permission blocks (decompose or allowlist/allow-once for confirmed in-scope false positives; stop and escalate real risks).

## Isolate Writes, Recover, and Finish

- **One writer per worktree:** Give concurrent writers separate worktrees and distinct scratch ports/sockets/DBs; keep reviewers read-only. Record baseline SHA, verify HEAD/merge-base before branching, and prune stale worktrees first.
- **Least privilege & history decoupling:** Grant only task-scoped permissions. Preserve history with commit SHAs or lightweight tags rather than long-lived branches; pin any `HOLD` to specific files with explicit release conditions.
- **Short-lived stateless sessions:** Scope workers to one contract and reclaim on acceptance; pause predecessor goals and heartbeats during orchestrator handoff to avoid split-brain orchestration.
- **Safe retries & deduplication:** Classify failures before retrying transient steps; query uncertain external submissions instead of resending blindly; fix broken tools directly. Deduplicate heartbeats/notifications by event ID or state hash, and treat worker completion as a progress event—not root completion.

## Cognitive Model Delegation Matrix

Apply these defaults only when the user leaves model or effort unspecified; respect explicit choices and never alter the parent's model picker. Keep fast mode off unless requested. Default reasoning to `high` for orchestration and planning, and `xhigh` for primary code implementation on `antigravity/gemini-4-neon` (falling back to `high` only if a host launcher rejects `xhigh`); on `gpt-6.3-astra`, reserve `xhigh` or `max` strictly for hardcore deadlocks or formal proofs. Never assign gateway-proxied models (often truncated to 16k–32k context) to global orchestration or multi-file planning.

| Delegated Work | Default Model | Effort | Guidance |
| --- | --- | --- | --- |
| Top-level architecture & invariants | `pi/openai-codex/gpt-6.3-astra` | `high` | Formal types, schemas, and state machines (`Schema-as-Spec`); `xhigh` only for hardcore deadlocks. |
| Plan advisory & hardcore troubleshooting | `pi/openai-codex/gpt-6.3-astra` | `high` | Read-only advisor on invariants (non-blocking) and deep concurrency/protocol deadlocks; lead keeps control. |
| Root orchestration (Tier 1) & complex Domain Leads (Tier 2) | `antigravity/gemini-4-neon` | `high` | Alternative: `antigravity/gemini-4-carbon`. Schema locking, domain slicing, and milestone integration. |
| Architecture review, planning & task decomposition | `antigravity/gemini-4-neon` | `high` | Alternative: `antigravity/gemini-4-carbon`. Prune accidental complexity; slice into 3–6 contracts bound to single-command E2E. |
| Simple Domain Leads, UX walkthrough, PRDs & research | `antigravity/gemini-4-hydrogen` | `high` | Lightweight domain coordination, fresh-session UX walkthrough, PRDs, and long-document synthesis. |
| Copywriting & marketing | `antigravity/gemini-4-hydrogen` | `medium` | Natural human tone; zero code-defense boilerplate. |
| Primary code implementation | `antigravity/gemini-4-neon` | `xhigh` | Vertical slice TDD, non-trivial features, and complex refactoring (avoid `gpt-6.2-sol`; fall back to `high` only if a launcher rejects `xhigh`). |
| Repetitive tasks & metadata | `pi/openai-codex/gpt-6.1-terra` | `low` | Boilerplate, mechanical edits, commit messages, and metadata. Equivalent alternative: `codebuddy/deepseek-v4.1-flash` (this tier only). |

## Model Behavioral Profiles and Counter-Bias Rules

Every model family carries systematic biases alongside its strengths. When mixing model families across orchestration, implementation, and review, apply explicit counter-bias guardrails instead of treating any single model's verdict as infallible:

| Model Family | Core Strengths | Systematic Failure Modes | Orchestrator Counter-Bias Rules |
| --- | --- | --- | --- |
| Codex / Astra (`gpt-6.3-astra`; `gpt-6.2-sol` retired from coding defaults) | High-precision formal modeling under locked specs; catching real invariant, concurrency, and type bugs. | Over-conservative formalism: fixating on 0.01% edge cases, preserving phantom backward-compatibility shims on unreleased systems, inventing non-architectural procedural gates, and self-testing temporary harnesses. | Confine to top-level formal modeling or non-blocking read-only advisory (`review-evidence` caps blocking authority). Audit outputs actively to prune legacy shims, micro-subclass bloat, and defensive padding. |
| Gemini Orchestrators & Coders (`gemini-4-neon`, `gemini-4-carbon`, `gemini-4-hydrogen`) | Holistic system architecture, decisive green-field schema collapse, fast convergence without defensive bloat; primary code implementation on `gemini-4-neon` (`xhigh`). | Two opposing risks: (1) silent omissions or skipped requirements when unverified against an explicit checklist; (2) submissive deference to strict reviewers—blindly patching toward `APPROVE` and surrendering scope control on `REJECT`. | Verify every deliverable against an exhaustive completion checklist and fresh execution checks before closeout. When receiving reviewer `REJECT` findings, adjudicate severity first and exercise orchestrator veto over out-of-scope, ceremonial, or throwaway-fixture nits. |
