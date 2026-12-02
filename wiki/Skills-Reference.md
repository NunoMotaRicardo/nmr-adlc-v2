# Skills & Agents Reference

Quick lookup table for all **11 skills** (`skills/`), **5 dedicated agents** (`agents/`), and **6 optional GitHub App identities** in **adlc**.

---

## Skills (`skills/`)

| Skill | Purpose | Runs in | Bot Identity | Guardrails |
|---|---|---|---|---|
| **`setup`** | Configure or migrate a repo's v2 `.sdlc/` contract, `role`, `folders`, `identities`, `auto_merge`, `.github/` templates, `CODEOWNERS`, and wiki sync | Main thread (interactive) | Default user | 1 question at a time; never overwrites without asking; **never commits or pushes**. |
| **`analyst`** | Optional upstream ideation & long-term planning: manages `plan` issues + Hot/Cold `<plans>/active/`, dispatches discovery skills, writes unified `<decisions>/` + evergreen `<user_docs>/`, files PM Requests | Main thread | `identities.analyst` | Optional — clear small asks skip `analyst` and go straight to `pm`. Hard ≤80-line `0-plan_map.md`. |
| **`brainstorm`** | Relentless 1-question-at-a-time interview with recommended answers | Main thread (interactive) | — | Writes no files; returns resolved work items to `analyst` or `pm`. |
| **`research`** | Primary-source investigation for one concrete question | Background subagent | — | Every claim requires primary citation; secondary sources explicitly flagged. |
| **`prototype`** | Throwaway logic (terminal) or UI (`?variant=` switcher) worktree + optional `artifacts/` snapshots | Isolated worktree | — | Never merges; never writes to real stores; only verdict, Decision Record, and `artifacts/` survive. |
| **`diagnose`** | Local, reproducible, read-only root-cause analysis | Local / read-only | — | Never modifies code or data; proves causality; live production ops out of scope. |
| **`pm`** | Main delivery control plane: receives 5 Request types, slices vertical coding sub-issues, chooses parallel fan-out vs. batch, launches delivery immediately (unless gated), runs Acceptance Audits → `Review` / `Sign-Off` | Main thread (or `agents/pm.md`) | `identities.pm` | **Never closes PM Requests** (human-only); `Sign-Off` is non-blocking; never writes app code. |
| **`implement`** | Autonomous delivery orchestrator: single issue, parallel multi-worktree fan-out (default), or sequential batch (`pm`/user choice); runs `coder` → `tester` (`S`/`M`) → `reviewer` → auto-merge | Main thread orchestrating `agents/` | Delegates per agent | Respects `CODEOWNERS`, CI checks, escalation labels, and 3-round review cap. |
| **`improve`** | Self-improvement loop: collects `Suggested .sdlc/ updates` / `Suggested plugin improvements` from agent reports, files local items as `self-improvement` issues and anonymised plugin items as `plugin-feedback` issues in the plugin repo | Main thread → `agents/improver.md` | `identities.improver` (falls back to `pm`) | Never commits or edits plugin files; `self_improvement.mode: ask` shows plugin drafts first. |
| **`security`** | On-demand read-only OWASP-baseline SAST (`full` / `changes` / `branch`), severity-ranked report saved under `security.report_dir` | Main thread | — | Never a gate; defers to the repo's CI SAST; fixes go through `pm` → `implement`. |
| **`pr-review`** | Standalone entrypoint invoking `agents/reviewer.md` on any PR or branch | Main thread → `agents/reviewer.md` | `identities.reviewer` | Read-only if no PR exists; `auto_merge` defaults to off when invoked manually. |

---

## Dedicated Agents (`agents/`)

| Agent | File | Bot Identity | Owns |
|---|---|---|---|
| **PM** | `agents/pm.md` | `identities.pm` | Autonomous Request slicing, sub-issue linking, dependent unblocking, Post-Delivery Acceptance Audits (`Review` vs. `Sign-Off`) |
| **Coder** | `agents/coder.md` | `identities.coder` | Worktree TDD implementation, lean `# why` docstrings, atomic `<specs>/` + `<user_docs>/` updates, fast gates, PR creation & feedback fixes |
| **Tester** | `agents/tester.md` | `identities.tester` | Fresh-context adversarial/edge-case/integration tests from Issue ACs + `<specs>/` + diff, full test suite, PR Test Verification Report |
| **Improver** | `agents/improver.md` | `identities.improver` (falls back to `pm`) | Fresh-context classification of suggestions into local vs. plugin items, de-duplication, anonymised drafts; read-only |
| **Reviewer** | `agents/reviewer.md` | `identities.reviewer` | Fresh-context unified two-axis review (incremental rounds 2–3), inline suggestions, `APPROVE`/`REQUEST_CHANGES`, autonomous squash-merge under `CODEOWNERS` & escalation rules |

---

## Capability Tiers, Briefs & Completion Bar

- **Tiers, not model names.** Agents declare **deep** (`analyst`, `pm`, security-sensitive review), **balanced** (`coder`, `diagnose`, `reviewer` minimum) or **fast** (`tester` writing, mechanical checks). Optional `model_hints` in `sdlc-config.yml` maps tiers to concrete models; commit trailers and signatures still record the exact model that ran.
- **Brief contract.** Every agent handoff is Goal · Ref · Files in scope · Config · Done-when, passed as references. Missing testable ACs, scope or gate commands → agent returns `MISSING_SCOPE` and stops (`coder` → `pm`).
- **Completion bar.** Delivered = ACs verified, mandatory gates passed or escalated with evidence, docs/specs updated, and **one** final report. 3 failed rounds on the same gate → stop and escalate with evidence.

Details: `docs/sdlc-contract.md`.

---

## Common Prompts — What to Say

| Goal | Prompt / Command | Skill triggered |
|---|---|---|
| Configure or migrate a repo to v2 `.sdlc/` | `/setup` or *"Set up `.sdlc/` for this repo"* | `setup` |
| Explore a diffuse or long-term initiative | `/analyst` or *"Open a plan for regional sync"* | `analyst` |
| Stress-test an idea interactively | `/brainstorm` | `brainstorm` |
| Check how a library/API behaves at pinned version | *"Research how library X handles retries"* | `research` |
| Try 3 UI layouts or test a state machine live | *"Prototype 3 layout variants for the symbol view"* | `prototype` |
| Prove root cause of a local defect | *"Diagnose why archived accounts return 0"* | `diagnose` |
| Submit a feature/bug/improvement/security/platform ask | `/pm add CSV export` or *"Deliver Request #18"* | `pm` (`slice.md` → `implement`) |
| Check what needs your attention (`Review` & `Sign-Off`) | *"What needs my attention?"* / `/pm verify #18` | `pm` (`verify.md`) |
| Run autonomous delivery on coding sub-issues | `/implement 42` or `/implement 42, 43, 44` | `implement` (single / `parallel.md` / `batch.md`) |
| Scan for security issues | `/security branch` | `security` |
| Feed lessons back into `.sdlc/` or the plugin | `/improve` | `improve` |
| Run an ad-hoc two-axis review on a PR/branch | `/pr-review 88` or `/pr-review main` | `pr-review` (`agents/reviewer.md`) |
