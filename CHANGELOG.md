# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added
- Capability tiers (`deep`/`balanced`/`fast`) assigned to skills and agents, with optional `model_hints` in `sdlc-config.yml`. No model names are hard-coded; commit trailers and signatures still record the exact model used.
- Brief contract (Goal · Ref · Files in scope · Config · Done-when, references only) for every agent handoff, with stop-on-missing-scope (`MISSING_SCOPE`) in `coder`, `tester`, `reviewer`, and `pm` slicing, plus a token-economy list.
- Completion bar and single consolidated final report in `implement`; "3 failed rounds on the same gate → escalate with evidence" now also covers `tester` fix cycles (previously 2).

## [0.1.0] - 2026-12-02

### Added
- v2 `.sdlc/` repository contract with 3 explicit repo roles (`standalone`, `project`, `target`), bidirectional `repos.yml` ↔ `project_repo` wiring, and 4 orthogonal documentation folders (`plans`, `decisions`, `specs`, `user_docs`) declared in `sdlc-config.yml`.
- Canonical role-specific GitHub Issue Forms (`request.yml`, `bug.yml`, `plan.yml`, `idea.yml`, `research.yml`, `work-item.yml`, `operational.yml`, `parent.yml`, `config.yml`), `pull_request_template.md`, and `CODEOWNERS` under `templates/github/`.
- Optional upstream `analyst` skill managing `plan` issues and Hot/Cold `<plans>/active/` folders (`0-plan_map.md` ≤80 lines, `log.md`, `artifacts/`, `archive/`), unified immutable `<decisions>/`, and structured PM Request handoffs.
- Refocused `pm` delivery control plane (`Review` blocking vs. non-blocking `Sign-Off` states, human-owned Request closure, Post-Delivery Acceptance Audits, parallel-vs-batch execution strategy).
- Dedicated fresh-context agent definitions under `agents/` (`pm.md`, `coder.md`, `tester.md`, `reviewer.md`) supporting tiered pipelines (`XS` vs. `S`/`M`), parallel multi-worktree fan-out, unified two-axis PR review with incremental re-reviews, and autonomous squash-merge under `CODEOWNERS` and escalation guardrails.
- Shared multi-tool 5-role GitHub App identity support (`identities.{analyst,pm,coder,tester,reviewer}`), dependency-free `scripts/adlc-bot-token` helper, and standardized `Tool:`/`Model:` commit trailers + GitHub attribution footers.
- Full multi-agent manifests (Antigravity, Claude Code / Copilot CLI, Codex, Cursor, Gemini CLI), user documentation wiki, and CI validation.

[Unreleased]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/releases/tag/v0.1.0
