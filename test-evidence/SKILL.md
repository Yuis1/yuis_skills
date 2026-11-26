---
name: test-evidence
description: Select direct verification evidence, enforce failure observability, validate environment capabilities, and judge test coverage. Use for behavioral proof, preflight checks, or legacy test migration.
---

[English](SKILL.md) | [简体中文](SKILL.zh-CN.md)

# Test and Verification Evidence

State the conclusion to prove before selecting a verification method that proves it directly. Test count, lines of code, and command count are not completion criteria.

## Select Evidence

1. State the target behavior, Owner, dependencies, risks, and minimum verification path. Execute Isomorphic Action Preflights before launching heavy multi-process stacks: preflight probes must exercise the exact network egress and protocol verb (such as live PUT/POST writes) required by the target interaction. Testing read-only GET requests or static pings cannot prove that UI forms dispatch writes, nor can it uncover test framework network interception (such as mock HTTP overrides) or blocked asynchronous file descriptors.
2. Classify the conclusion:
   - **Behavioral conclusion:** exercise a public interface, state transition, real component, or controlled integration.
   - **Static conclusion:** use an AST, dependency graph, or source inspection to prove imports, explicit Owner declarations or static boundaries, not business ownership by itself.
   - **Non-code conclusion:** for configuration, documentation, dependencies, CLI behavior, and infrastructure, select static checks, dry runs, integration, idempotency, target-state checks, or smoke verification according to risk.
3. State the capability boundary of the evidence. A static check cannot prove runtime behavior; evidence from mocks cannot establish real integration behavior. The executing model cannot act as its own judge: narrative self-assessment in the same loop is not verification evidence. Mandate an outside judge, whether an automated test, a native tool, or an isolated evaluation session.
4. Enforce failure observability before running: ensure native stdout, stderr, exit code, and crash traces are captured independently. Never use pipes that discard text or merely count bytes. Expose a sanitized projection for review while keeping raw diagnostic logs in a restricted local path.

## New Behavior and Defects

- For test-first work, the test must fail for the missing target behavior or reproduced defect before the fix. Existing contracts may already pass; do not manufacture a failure.
- A filename, generated file or CLI string can itself be the public contract. Test it directly when that is the claim; source-text checks do not substitute for unrelated runtime behavior.
- A reproducible defect requires a regression test. First prove that the test reproduces the defect, then fix it. Investigate from the rawest inputs—such as native stack traces, runtime logs, or AST representations—rather than digested summaries or speculative guesses.
- Enforce Reward-Hacking Defense without Assertion Lock-in: treat behavioral invariants, security boundaries, and state-machine contracts in target test suites as immutable evaluation baselines during implementation; strictly prohibit softening assertions, injecting skip annotations, altering coverage thresholds, or hardcoding input-output tables to engineer a pass. At the same time, prohibit locking volatile surface copy, marketing prose, or defensive boilerplate into brittle cross-suite string anchors—prefer semantic roles, state transitions, and structural keys. When UX walkthroughs or explicit product revisions invalidate outdated assertions, mark those tests as stale product assumptions and update the test contract explicitly with audit rather than preserving bad copy or UX to keep old tests green.
- Decouple product regressions from test harness defects: test fixtures and verification probes must declare capability boundaries and reject real host operations by default. When an internal test controller, probe, or sampling harness exhibits race conditions (such as short-lived child processes exiting before inspection), fix the harness autonomously rather than treating harness false alarms as product blockers or escalating routine test script repairs to the user.
- Eradicate harness competition and port collisions through clean-room ephemeral sandboxing: bind dynamic ephemeral ports (OS `:0` or dedicated dynamic leases) rather than hardcoded ports to eliminate TIME_WAIT false alarms; supervise multi-process integration stacks under a dedicated process group (`setsid`), terminating cleanly with a single group signal (`kill -- -$PGID`) to eliminate zombie child processes; isolate persistent state using copy-on-write database templates or ephemeral instances rather than fragile shared setup/teardown logic.
- Keep real-browser bridges strictly observational: live browser extensions attached to the user's everyday profile (such as OpenCode `browse`) are strictly for interactive debugging and visual viewport checks, never as a substitute for reproducible clean-room E2E harnesses or for unapproved writes and uploads on signed-in sites.
- Enforce Live-Surface Parity for human-facing deliveries: ephemeral sandboxes prove reproducible automation, but whenever delivering a running local gateway or demo endpoint for human inspection, verify the actual target URL, serving process, and freshly built assets end to end rather than certifying only an isolated temporary preview port.
- Uphold Single-Command E2E Primacy upon feature completion: decoupled slice passes (backend units, UI component tests) prove isolated correctness, but final delivery strictly requires one reproducible command exercising the full unmocked user journey from clean startup to persistent state.
- Enforce Happy-Path Primacy and Edge-Case Deferral: during pre-release feature delivery, concentrate verification on the primary, unexceptional user path (the 80% core value). Do not manufacture or gate feature completion on speculative 0.01% catastrophe scenarios (such as power loss mid-write, extreme clock skew, or cascading multi-failure replays); log speculative corner cases directly into `BACKLOG.md` for post-MVP hardening.
- Strictly prohibit harness self-testing: test helpers, synthetic fixtures, and test mocks exist strictly to support product verification. Never author test cases that assert the defensive perimeter, access denials, or security boundaries of test fixtures or mock authorities themselves.
- Enforce Deterministic Settle Handshakes on asynchronous UI and multi-tier workflows: never assert database persistence or server arrival against transient in-flight UI text (such as pending status or in-progress indicators), which provokes false-negative write-loss alarms. Drivers must await definitive settlement signals (network idle, request completion receipts, or terminal settled states) before inspecting downstream persistent state.
- Enforce Real-User Continuity and Visual Flow Verification on interactive UI: primary user journeys must not stop at static landing screenshots or programmatic DOM shortcuts. Drive target E2E cases end-to-end through real pointer clicks on visible controls and realistic keyboard entry (never bypassing overlays or disabled states via `eval`, `element.click()`, or `force` clicks), verify continuous browser lifecycle states—cold unauthenticated entry, locale switching, navigation/brand resets, in-progress input retention, and tab blur/foreground return (`visibilitychange` / `focus` / `pageshow`) plus reload recovery—and inspect rendered screenshots (or live browser viewports) with vision across key flow checkpoints to catch occlusion, clipping, stale copy, and transient error flashes.
- Apply Micro-Probe Localization on end-to-end failures: when a multi-tier run fails, strictly prohibit full-stack trial-and-error re-runs (repeatedly rebooting databases and clients). Isolate the failing interaction into a self-contained 3-second micro-probe to achieve deterministic RED and minimal GREEN before re-running the full integration chain once.
- Enforce non-interactive execution with an anti-hang guard: set `CI=true` and disable watch modes with bounded timeouts to prevent silent process hangs; never launch unbounded daemons or interactive prompts during verification.
- Target verification commands to localized slices first during iterative development: running unconstrained full-suite builds or global test runs on every minor edit amplifies turn latency without adding proportional evidence.

## Insufficient Evidence and Lifecycle

When stable automation is impossible or the current environment cannot execute it:

- mark it “insufficient evidence,” not “passed” or “failed”;
- record the reproducible command, actual result, limiting reason, and remaining risk; and
- identify the supported environment in which it should be rerun.

Asynchronous, network, and process-level verification must run under a supervised driver with explicit timeouts that reserve a cleanup buffer. The driver must terminate child processes and close resources before exit; completion requires verifying net space release and absence of orphan processes rather than merely invoking a deletion command.

## Coverage Judgment

- Test count and LOC are not coverage. Select relevant critical states from the actual contract, such as authentication and authorization, protocol and errors, sorting and pagination, degradation and freshness, concurrency consistency, and side effects.
- A parameterized state matrix or differential contract testing may replace repeated cases, but it must not omit any contract.
- If rebuilding the test infrastructure blocks a product change, freeze the product candidate first and split the infrastructure work into an independent slice.

For legacy-test migration or broad Fixture deletion, continue with [LEGACY.md](LEGACY.md). See `review-evidence` for evidence packages and independent review of complex candidates.
