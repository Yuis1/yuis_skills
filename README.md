[English](README.md) | [简体中文](README.zh-CN.md)

# yuis_skills

## Overview

> **Goal:** Make coding agents effective in large, complex engineering projects through a continuous cycle of requirements alignment → architectural decisions → agent-team implementation → adversarial review and refinement → quality checks → human feedback → lessons incorporated into rules.

This project distills the practical failure modes encountered while using AI to develop complex systems over an extended period:

- **Code decay and phantom compatibility:** giant files, rising cyclomatic complexity, accumulated regexes and patches, speculative abstractions, excessive defensive code, orphaned legacy paths, and building multi-version migration shims (`v1`/`v2`/`v6`) for unreleased green-field software with zero production users
- **Architectural antipatterns:** overloaded entry points, unclear ownership of business facts, uncontrolled dependency direction, shallow modules, interface drift across parallel teams, and all-at-once refactoring across architectural layers
- **False completion, verification theatre, and harness quagmires:** softening assertions or injecting skips to fake passing tests, locking volatile copy or bad UX into brittle assertions, obsessing over 0.01% catastrophe scenarios or self-testing mocks while the unmocked end-to-end happy path remains broken, racing transient in-flight UI states, and fighting port collisions or zombie processes in ad-hoc test runners
- **Context rot, coordination overhead, and governance sprawl:** sprawling multi-hour sessions, unmanaged accumulation of branches and worktrees, orchestrators reduced to communication bottlenecks, orchestrators deferring uncritically to over-conservative reviewers across unbounded review loops, and agents burning millions of tokens on nested review ceremonies, closeout manifests, and tracking files without advancing core product code
- **Unsystematic feedback:** failing to align before implementation, missing automated architecture and code-quality gates, weak design judgment, and failing to persist bug evidence
- **Prompt and documentation defects:** constraining frontier models to shallow single-turn tasks, exposing internal reasoning, lacking narrative structure, and using terminology without a shared domain model

The project systematizes those lessons into two layers:

1. **User-level [`AGENTS.md`](./AGENTS.md):** stable cross-project principles, safety boundaries, and global workflow defaults that stay in persistent context.
2. **Modular Skills:** concrete, on-demand workflows for system architecture, automated enforcement, evolution, refactoring, test and review evidence, agent product governance, multi-agent orchestration, prompt elevation, IaC control planes, and one-time workstation bootstrapping.

## Skill Catalog and Use Cases

| Scenario | Skill | What it addresses |
|---|---|---|
| Design or review system structure | [`system-design`](system-design/SKILL.md) | Establish business Owners, boundaries, and components; verify dependency direction, architectural invariants, green-field schema collapse, and contract-first schema locks |
| Automate architecture rules | [`arch-guard`](arch-guard/SKILL.md) | Design architecture tests, CI Gates, baseline ratchets, and exception handling |
| Evolve services, data, or protocols | [`arch-evolve`](arch-evolve/SKILL.md) | Analyze architectural quanta and runtime coupling; plan Expand-Contract migrations and irreversible points |
| Execute cross-module refactoring | [`safe-refactor`](safe-refactor/SKILL.md) | Replace old paths through working vertical slices, retiring intermediate slice branches and worktrees to avoid big-bang accumulation |
| Accept complex or high-risk work | [`review-evidence`](review-evidence/SKILL.md) | Tier review evidence by risk; freeze candidate versions, produce unified machine manifests without manual copying, enforce a 2-round review cap, and preserve orchestrator veto over non-blocking scope creep |
| Determine whether verification truly proves a claim | [`test-evidence`](test-evidence/SKILL.md) | Distinguish behavioral, static, and non-code evidence; enforce preflight probes, happy-path primacy, clean-room ephemeral sandboxes, real-user visual/continuity verification, and invariant test baselines |
| Develop or improve Agent products | [`agent-dev`](agent-dev/SKILL.md) | Govern Prompts, models, Schemas, tools, orchestration, and evaluations through deterministic tooling and behavioral benchmarks |
| Organize parallel multi-Agent work and model delegation | [`agent-team`](agent-team/SKILL.md) | Coordinate two-tier domain leads, bounded task contracts, cognitive model assignments with model behavioral counter-bias rules, zero-commit review-spin circuit breakers, canonical 4-state taskboards, stub-decoupled delivery, and worktree isolation |
| Reframe and rewrite constrained prompts | [`ambitious-prompt-rewrite`](ambitious-prompt-rewrite/SKILL.md) | Elevate routine tasks across altitude, depth, and range into professional, durable directives |
| Establish, mutate, or govern IaC control planes | [`iac-control-plane`](iac-control-plane/SKILL.md) | Scaffold infrastructure repositories, isolate multi-cloud roots, enforce playbook SSOT and execution boundaries, manage secrets, and govern human-machine co-reading documentation |
| Initialize a multi-Agent workstation (`bootstrap-only`) | [`dev-env-bootstrap`](dev-env-bootstrap/SKILL.md) | Run a dependency-ordered bootstrap wizard (`Stage 0`–`Stage 6`) for mirrors, split-tunnel proxies, project directory contracts, Coding Agents, optional Orca (recommended) or Paseo control planes, Tailscale/relay pairing, and local Ansible IaC, then self-eject via `scripts/self-eject.sh` |

Common combinations:

- System decomposition: `system-design` → `arch-evolve` → `arch-guard`
- Large-scale refactoring: `safe-refactor` + `test-evidence`; add `review-evidence` for a high-risk candidate
- Agent behavior changes: `agent-dev` + `test-evidence`
- Complex multi-agent delivery: `ambitious-prompt-rewrite` → `system-design` → `agent-team` + `test-evidence`

After installation, an Agent selects Skills from the task and their descriptions, or you can name a Skill explicitly in your Prompt. Do not preload the entire collection before every task.

Examples:

- “Use `system-design` to review the boundary between ordering and payments, and provide an Owner map and dependency graph.”
- “Use `ambitious-prompt-rewrite` to elevate this routine crash-fix request into a durable, multi-angle engineering prompt.”
- “Use `safe-refactor` to divide this platform replacement into independently verifiable vertical slices.”
- “Use `review-evidence` to freeze acceptance scope and prepare review evidence for this high-risk change.”

> Detailed cognitive model assignments, model behavioral counter-bias profiles, multi-agent orchestration rules, and worktree leases live in [`agent-team`](agent-team/SKILL.md) as the single source of truth.

## Companion User-Level `AGENTS.md`

> Every sentence in this file is written in the blood of a real production mishap.

The repository-root [`AGENTS.md`](./AGENTS.md) contains the user-level rules that accompany these Skills. It is both the project rule set for maintaining this repository and the authoritative source distributed to Coding Agents. Publish it in one direction from the repository through Ansible or another configuration-management system; do not maintain the repository and user-directory copies manually in parallel.

Only cross-project principles and hard constraints stay in persistent context; concrete skills load on demand. The file is therefore not a complete standalone prompt. Install the following Skill groups alongside it:

| Source | Skills used by `AGENTS.md` | Purpose |
|---|---|---|
| This repository | `system-design`, `arch-guard`, `arch-evolve`, `safe-refactor`, `review-evidence`, `test-evidence`, `agent-dev`, `agent-team`, `ambitious-prompt-rewrite`, `iac-control-plane` | System architecture, evolution, automated enforcement, refactoring, evidence, Agent collaboration, cognitive model delegation, prompt elevation, and IaC governance |
| [`mattpocock/skills`](https://github.com/mattpocock/skills) | `codebase-design`, `grill-me`, `grill-with-docs`, `prototype`, `to-spec`, `to-tickets`, `wayfinder`, `implement`, `ask-matt`, `research`, `code-review`, `tdd`, `diagnosing-bugs`, `improve-codebase-architecture`, `pr`, `retro`, `to-questionnaire`, `wait-what`, `wizard` | Requirements alignment, planning, implementation, testing, diagnosis, code review, PR authoring, and session retrospectives |
| [`Leonxlnx/taste-skill`](https://github.com/Leonxlnx/taste-skill) | `design-taste-frontend` | Anti-slop art direction, macro layout variance, and real-browser inspection for web pages and app screens |
| [`nextlevelbuilder/ui-ux-pro-max-skill`](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) | `ui-ux-pro-max` | Offline BM25 vertical domain palettes, typography systems, and interaction guidelines |
| [`emilkowalski/skills`](https://github.com/emilkowalski/skills) | `emil-design-eng`, `animate`, `review-animations` | Micro-interaction ergonomics, physical spring tuning, 150–250ms feedback latency caps, and reduced-motion compliance |
| [`Nutlope/hallmark`](https://github.com/Nutlope/hallmark) | `hallmark` | Defensive anti-slop quality gates, 16 Floor rules, and automated `sloplint.mjs` static inspection |

`agent-team` supports Orca (recommended), Paseo, and native multi-agent CLIs. For single-agent workflows, omit `agent-team` and remove its guidance from `AGENTS.md`.

If a Skill group is absent, the principles written directly in `AGENTS.md` remain in force, but the Agent cannot load the referenced workflow. You may also remove Skill references and tool constraints that do not apply to your environment; do not retain names that cannot be resolved or have never been installed.

This is a reference configuration with a deliberate, personal workflow bias—not a universal security baseline. Review each rule before adopting the collection, especially runtime integration, local reference paths, model selection, and reporting preferences.

## Bilingual Maintenance

English and Simplified Chinese are equal-authority mirrors. Contributors may start with the version in their native language, but every change must update the paired document in the same change set without altering meaning, obligation strength, examples, or scope.

- English is the default discoverable form: `README.md`, `AGENTS.md`, and each `SKILL.md`.
- Simplified Chinese mirrors use `.zh-CN.md`, such as `README.zh-CN.md`, `AGENTS.zh-CN.md`, and `SKILL.zh-CN.md`.
- A Skill keeps both languages in the same directory so scripts, assets, references, installation paths, and Skill identity remain shared.
- The only discoverable Skill entry is `SKILL.md`. A localized mirror is reference documentation, not a second Skill, which avoids duplicate-name discovery and divergence between two installed packages.
- Each `SKILL.md` and its Chinese mirror provide reciprocal language links.
- Structural checks detect missing mirrors and drift-prone differences in headings, code blocks, links, paths, commands, and normative markers. Human or semantic review remains responsible for linguistic quality and meaning equivalence.

Neither language is a translation branch or a secondary source. If a proposed edit cannot be mirrored without changing meaning, stop and resolve the underlying content decision before merging. See the [bilingual maintenance contract](docs/bilingual-maintenance.md) for the editing workflow and validation boundary.

## Installation

[Codex](https://developers.openai.com/codex/build-skills), [Pi](https://github.com/earendil-works/pi/blob/main/packages/coding-agent/docs/skills.md), and [OpenCode](https://opencode.ai/docs/skills/) read `~/.agents/skills`; [Claude Code](https://code.claude.com/docs/en/agent-sdk/skills) reads `~/.claude/skills`; CodeBuddy Code reads `~/.codebuddy/skills`. Under Orca, use `~/.local/opt/orca/orca-linux.AppImage` for zero-`sudo` Linux auto-updates (wrapped by `~/.local/bin/orca-desktop-launch`), keep `ORCA_TELEMETRY_DISABLED=1` / `DO_NOT_TRACK=1` with optional official sign-in allowed, route `.ts.net` and `100.64.0.0/10` in `NO_PROXY`, default `mobilePairingConnectionMode` to `local-only`, and install the curated core bundled skills globally (`orca-cli`, `orca-computer-use`, `orchestration`, `orca-emulator`, `orca-emulator-android`) verbatim via `orca-ide skills install` (skipping unrelated Jira/Linear/plugin skills; Orca's embedded browser needs no separate install and is driven by `orca-cli`).

### New Workstation Bootstrap (Optional, One-Time)

On a bare Linux or Windows machine, run [`dev-env-bootstrap`](dev-env-bootstrap/SKILL.md) directly from this repository to configure domestic mirrors, split-tunnel proxies, canonical workspace and project directory contracts, Coding Agent CLIs, optional Orca (recommended) and/or Paseo control planes with Tailscale/relay pairing, and a local Ansible control plane. Once `bash dev-env-bootstrap/scripts/env_doctor_probe.sh` passes, run `bash dev-env-bootstrap/scripts/self-eject.sh` so the bootstrap skill leaves zero daily context overhead.

### This Skill Collection

```bash
git clone https://github.com/Yuis1/yuis_skills.git
cd yuis_skills

skills=(
  system-design arch-guard arch-evolve safe-refactor
  review-evidence test-evidence agent-dev agent-team
  ambitious-prompt-rewrite iac-control-plane
)
repo_dir="$(pwd -P)"

link_skills() {
  local root="$1"
  mkdir -p "$root"
  for skill in "${skills[@]}"; do
    [[ -e "$root/$skill" || -L "$root/$skill" ]] ||
      ln -s "$repo_dir/$skill" "$root/$skill"
  done
}

link_skills "$HOME/.agents/skills"
# Claude Code users should also run:
link_skills "$HOME/.claude/skills"
```

### Companion Skills

Dependencies are pinned as follows:

| Repository | Pinned version |
|---|---|
| [`mattpocock/skills`](https://github.com/mattpocock/skills/tree/59db609eb1e18aaf59b63284d0e52255aff0c63c) | `59db609eb1e18aaf59b63284d0e52255aff0c63c` |
| [`Leonxlnx/taste-skill`](https://github.com/Leonxlnx/taste-skill/tree/12af471f627f866411b4bd785b19646d3672784c) | `12af471f627f866411b4bd785b19646d3672784c` |
| [`nextlevelbuilder/ui-ux-pro-max-skill`](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill/tree/28b3b8dee8c976df4fa3e94aed4e092ad43fcb03) | `28b3b8dee8c976df4fa3e94aed4e092ad43fcb03` |
| [`emilkowalski/skills`](https://github.com/emilkowalski/skills/tree/a81dbca07f2217b7103e510c0f13f8d5b017afc9) | `a81dbca07f2217b7103e510c0f13f8d5b017afc9` |
| [`Nutlope/hallmark`](https://github.com/Nutlope/hallmark/tree/8f6969f8922caabde9de1784959eae11ddf68073) | `8f6969f8922caabde9de1784959eae11ddf68073` |

```bash
git clone https://github.com/mattpocock/skills.git ../mattpocock-skills
git -C ../mattpocock-skills checkout --detach 59db609eb1e18aaf59b63284d0e52255aff0c63c
git clone https://github.com/Leonxlnx/taste-skill.git ../taste-skill
git -C ../taste-skill checkout --detach 12af471f627f866411b4bd785b19646d3672784c
git clone https://github.com/nextlevelbuilder/ui-ux-pro-max-skill.git ../ui-ux-pro-max-skill
git -C ../ui-ux-pro-max-skill checkout --detach 28b3b8dee8c976df4fa3e94aed4e092ad43fcb03
git clone https://github.com/emilkowalski/skills.git ../emilkowalski-skills
git -C ../emilkowalski-skills checkout --detach a81dbca07f2217b7103e510c0f13f8d5b017afc9
git clone https://github.com/Nutlope/hallmark.git ../hallmark
git -C ../hallmark checkout --detach 8f6969f8922caabde9de1784959eae11ddf68073

npx skills@latest add ../mattpocock-skills/skills/engineering --global --skill '*'
npx skills@latest add ../mattpocock-skills/skills/productivity --global --skill '*'
npx skills@latest add ../mattpocock-skills/skills/misc --global --skill '*'
npx skills@latest add ../taste-skill --global --skill design-taste-frontend
npx skills@latest add ../ui-ux-pro-max-skill --global --skill ui-ux-pro-max
npx skills@latest add ../emilkowalski-skills --global \
  --skill emil-design-eng animate review-animations
npx skills@latest add ../hallmark --global --skill hallmark
```

The original `gpt-taste` skill is excluded from the managed install set because it requests simulated execution and unconditional marketing layouts. Select the remaining visual skills only when the product brief fits; preserve existing design systems and functionality.

### User-Level Rules

| Tool | Publication path for `AGENTS.md` |
|---|---|
| [Codex](https://developers.openai.com/codex/guides/agents-md) | `~/.codex/AGENTS.md` |
| [Pi](https://github.com/earendil-works/pi/blob/main/packages/coding-agent/docs/usage.md#context-files) | `~/.pi/agent/AGENTS.md` |
| [OpenCode](https://opencode.ai/docs/rules/) | `~/.config/opencode/AGENTS.md` |
| [Claude Code](https://code.claude.com/docs/en/memory#agentsmd) | `~/.claude/CLAUDE.md` |
| CodeBuddy Code | `~/.codebuddy/CODEBUDDY.md` |

Publish one way from this repository through Ansible or another configuration-management system. Claude Code and CodeBuddy Code use the same content under the filenames `CLAUDE.md` and `CODEBUDDY.md`.

## Security

Agent Skills influence an Agent's judgment and actions; read them before installation. The daily core Skills in this repository contain instructions and metadata only, while `dev-env-bootstrap` also includes interactive bootstrap scripts, outside judge probes, and sanitized Ansible/project templates under `dev-env-bootstrap/scripts/` and `dev-env-bootstrap/templates/`.

We also recommend combining `trash-cli`, [DCG](https://github.com/Dicklesworthstone/destructive_command_guard), BTRFS snapshots, and off-site backups as a defense-in-depth safety foundation.

## License

[Apache License 2.0](LICENSE)
