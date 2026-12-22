# Skills & Agents Reference

Quick lookup table for all **14 skills** (`skills/`), **6 dedicated agents** (`agents/`), and **7 optional GitHub App identities** in **adlc**.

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
| **`pm`** | Main delivery control plane: receives 5 Request types, slices vertical coding sub-issues, checks file overlap, chooses parallel fan-out vs. batch (or optional stacked), launches delivery immediately (unless gated), runs Acceptance Audits → `Review` / `Sign-Off` | Main thread (or `agents/pm.md`) | `identities.pm` | **Never closes PM Requests** (human-only); `Sign-Off` is non-blocking; never writes app code. |
| **`implement`** | Autonomous delivery orchestrator: single issue, parallel multi-worktree fan-out (default), sequential batch (`pm`/user choice), or optional stacked PRs for dependent chains; runs `coder` → `tester` (`S`/`M`) → `reviewer` → auto-merge | Main thread orchestrating `agents/` | Delegates per agent | Respects `CODEOWNERS`, CI checks, escalation labels, and 3-round review cap. |
| **`improve`** | Self-improvement loop: collects `Suggested .sdlc/ updates` / `Suggested plugin improvements` from agent reports, files local items as `self-improvement` issues (added to the `github.project` board in Backlog and read back; the report notes misses or "board placement skipped") and anonymised plugin items as `plugin-feedback` issues in the plugin repo | Main thread → `agents/improver.md` | `identities.improver` (falls back to `pm`) | Never commits or edits plugin files; `self_improvement.mode: ask` shows plugin drafts first. See [Plugin Feedback Loop](#plugin-feedback-loop). |
| **`security`** | On-demand read-only OWASP-baseline SAST (`full` / `changes` / `branch`), severity-ranked report saved under `security.report_dir` | Main thread | — | Never a gate; defers to the repo's CI SAST; fixes go through `pm` → `implement`. |
| **`audit`** | On-demand repeatable metrics (`.sdlc/audit.yml`, code and live): compares each run with the last one and a fixed reference, reviews code architecture (most-changed code first), checks declared producer contracts, reports findings, saved with `baseline.json` under `audit.report_dir` | Main thread | — | Read-only; a new or changed command needs your yes; commits nothing; picked findings go to `pm`. |
| **`pr-review`** | Standalone entrypoint invoking `agents/reviewer.md` on any PR or branch | Main thread → `agents/reviewer.md` | `identities.reviewer` | Read-only if no PR exists; `auto_merge` defaults to off when invoked manually. |
| **`ci-setup`** | Checks and prepares the machine and repo for agent CI: engine (via `scripts/adlc-ci-engine`), image, `ci` block, bot, dry run, required check | Main thread | — | Never runs sudo; tells you the command instead. Re-runnable. |
| **`ci`** | On-demand agent CI (`ci.provider: agent`): runs the configured steps in a container on a PR head SHA and posts the commit status | Main thread → `agents/ci.md` | `identities.ci` (falls back to `tester`) | Untrusted PRs run only after you confirm the SHA; local refs get a text-only report. |

---

## Dedicated Agents (`agents/`)

| Agent | File | Bot Identity | Owns |
|---|---|---|---|
| **PM** | `agents/pm.md` | `identities.pm` | Autonomous Request slicing, sub-issue linking, dependent unblocking, Post-Delivery Acceptance Audits (`Review` vs. `Sign-Off`) |
| **Coder** | `agents/coder.md` | `identities.coder` | Worktree TDD implementation, lean `# why` docstrings, atomic `<specs>/` + `<user_docs>/` updates, fast gates, PR creation & feedback fixes |
| **Tester** | `agents/tester.md` | `identities.tester` | Fresh-context adversarial/edge-case/integration tests from Issue ACs + `<specs>/` + diff, targeted tests & fast checks (or full gates when no CI runs), PR Test Verification Report |
| **Improver** | `agents/improver.md` | `identities.improver` (falls back to `pm`) | Fresh-context classification of suggestions into local vs. plugin items, de-duplication, anonymised drafts; read-only |
| **CI** | `agents/ci.md` | `identities.ci` (falls back to `tester`) | Only with `ci.provider: agent`: runs default-branch `ci.steps` in a throwaway container on the PR head SHA, posts the `adlc/ci` commit status and a results comment; never edits code |
| **Reviewer** | `agents/reviewer.md` | `identities.reviewer` | Fresh-context unified two-axis review (incremental rounds 2–3), inline suggestions, `APPROVE`/`REQUEST_CHANGES`, autonomous squash-merge under `CODEOWNERS` & escalation rules |

---

## Capability Tiers, Briefs & Completion Bar

- **Tiers, not model names.** Agents declare **deep** (`analyst`, `pm`, security-sensitive review; skills `security` and `audit`), **balanced** (`coder`, `diagnose`, `reviewer` minimum) or **fast** (`tester` writing, mechanical checks). Optional `model_hints` in `sdlc-config.yml` maps tiers to concrete models; commit trailers and signatures still record the exact model that ran.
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
| Run autonomous delivery on coding sub-issues | `/implement 42` or `/implement 42, 43, 44` | `implement` (single / `parallel.md` / `batch.md` / optional `stacked.md`) |
| Scan for security issues | `/security branch` | `security` |
| Measure what got better or worse | `/audit` | `audit` |
| Review the structure where change is expensive | `/audit architecture src/` | `audit` |
| Feed lessons back into `.sdlc/` or the plugin | `/improve` or `/improve "<text>"` | `improve` |
| Run an ad-hoc two-axis review on a PR/branch | `/pr-review 88` or `/pr-review main` | `pr-review` (`agents/reviewer.md`) |
| Run agent CI on a PR (e.g. after a human push) | `/ci 88` | `ci` (`agents/ci.md`) |
| Set up agent CI on this machine/repo | `/ci-setup` | `ci-setup` |


---

## Plugin Feedback Loop

### Reporting a gap, bug or improvement
Open the public **Plugin Feedback** issue form in the plugin repo. Pick a **Kind** (`gap` = missing capability or guidance, `bug` = behaves differently from what it documents, `improvement` = works but could be better), name the affected skill, agent or template (or `unsure`), and give the plugin version. GitHub forms cannot set a label from a dropdown, so the maintainer applies the matching kind label at triage. `pm` then triages it: it links the issue as a sub-issue of the Request that implements it (so you can follow the fix from the issue, and on the project board it moves with that Request) or declines it with a reason, and closes it when that Request reaches Sign-Off. Full rule: `docs/sdlc-contract.md` -> *Plugin-Feedback Intake*. The issue is public: describe the problem generically and never paste secrets, private repo names, URLs or internal issue IDs.

### How skills capture gaps
Every skill ends with a one-line friction check that points to `skills/improve/capture.md`. If a plugin instruction was ambiguous, contradictory or forced an improvised step, the agent appends a generic, anonymised line to the `Suggested plugin improvements:` list in its report; silence is the normal outcome. Agents never file issues themselves. After a Request's Acceptance Audit (or on `/improve`), the `improve` skill collects these lists, classifies them (local vs. plugin), de-duplicates against existing issues and files them. `/improve "<text>"` runs the same path for a manual lesson.

### Modes, cap and privacy
- **`self_improvement.mode`:** `ask` (default) shows each plugin draft before filing; `auto` (opt-in) files plugin drafts after a clean scan with no confirmation, but any scan hit downgrades that draft to `ask`; duplicate comments are confirmed in every mode and capped at 3 per run; `off` reports suggestions in text only. Plugin issues go to a **public** repo.
- **No issue cap:** every new issue that survives dedupe and the safety scan is filed. Duplicate comments, aborted drafts and printed drafts are reported, not filed.
- **Privacy scan:** plugin-bound drafts get the full scan (repo identifiers, paths, URLs, hostnames, branch and project names, issue/PR IDs, emails, token-like strings). The text is normalised first (Unicode NFKC, zero-width characters stripped, split fragments collapsed, percent- and base64-decoded, case-insensitive) and non-ASCII look-alikes count as hits; a 32-40 hex string needs git context (`commit`, `sha`, a ref) to count as a commit SHA. Secret or token hits abort the draft (location shown, never the value; rotate the credential) instead of being redacted; in `ask` mode you see each removal as class and position, never the value. Local `self-improvement` drafts, filed in your own repo, are scanned for secrets, emails and home paths. The scan is a floor, not a guarantee, which is why `auto` is opt-in. Drafts the improver could not fully anonymise are marked `needs-scan` and are never auto-filed.
- **Fallback:** if `gh` is unauthenticated or filing fails, the scanned draft is printed for you to file by hand; no prefilled URLs are ever produced.

### The `accepted` gate
Public issues from authors other than the owner or role bots are only acted on once a maintainer applies the `accepted` label; see [Public Issues & the `accepted` Label](Planning-and-PM#public-issues--the-accepted-label).
