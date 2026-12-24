# Planning & PM

In **adlc** v2, upstream ideation/planning (**`analyst`**) and delivery management (**`pm`**) are cleanly separated:
- **`analyst`** is **optional** — use it for diffuse, multi-branch, long-term initiatives needing brainstorming, research, prototyping, or decisions.
- **`pm`** is the **main delivery control plane** — it receives structured Requests from you, `analyst`, an operations skill, or automated checks, converts them into target-repo coding sub-issues, drives autonomous delivery, and verifies that merged PRs actually satisfied the Request.

---

## Part 1: Optional Upstream Planning (`analyst`)

Skip `analyst` for clear features or straightforward bugs. Invoke `/analyst` when you want to explore a problem space over multiple sessions.

### Hot/Cold Plan Structure (`plan` Issue + `<plans>/`)
Each initiative has a GitHub **`plan` issue** (`plan.yml`) paired with `<plans>/active/<NN>-<slug>/`:
- **`0-plan_map.md` (HOT, hard cap ≤ 80 lines / ~1.5k tokens):** Live state only (Metadata + Work Items table + Active Blockers). Overwritten in place — never append dated narratives or superseded tables.
- **`log.md` (COLD, append-only):** Chronological session journal; appended to, rarely read in full.
- **`<N>-<slug>.md` (ON-DEMAND):** Created when item `<N>` gets real work, carrying a **5-line `## Current Verdict` header** at the top above dated findings.
- **`artifacts/` (COLD, agent-ignored):** Visual screenshots (`.png`), interactive HTML/JS prototypes, and data dumps preserved permanently for humans.

### Next Steps & Outputs
Each work item advances one step at a time (`brainstorm`, `research`, `prototype`, `diagnose`, `decide`, `record-decision`, `file-request`, `None`).
- **`record-decision`** writes one unified immutable Decision Record in `<decisions>/YYYY-MM-DD-<slug>.md` (and optionally updates an evergreen present-tense functional doc in `<user_docs>/`). Skipped for trivial tweaks.
- **`file-request`** opens structured PM Request issue(s) (`request-<type>.yml` or `bug.yml`) in the `project` (or `standalone`) repo for `/pm` to deliver, and links each one as a native sub-issue of the `plan` issue (plan → Request → `task`). If that link is missing, `pm` adds it at intake.
- **Retirement:** when every item reaches `None`, `analyst` runs `git mv <plans>/active/<NN>-<slug> <plans>/archive/<NN>-<slug>` and closes the GitHub `plan` issue.

---

## Part 2: Main Delivery Control Plane (`pm`)

`pm` runs interactively in the main thread (and also ships as an autonomous agent at `agents/pm.md`) under `identities.pm`.

### The 6 Request Types
Requests arrive in the **`project` repo** (or `standalone` repo) from any source — you, `analyst`, an operator skill, or security audits:

| Type | Label | Template |
|---|---|---|
| **Feature** | `feature` | `request-feature.yml` — new user-facing or system capability |
| **Bug** | `bug` | `bug.yml` — defect (blank `Mechanism` → `pm` dispatches `diagnose` first) |
| **Improvement** | `improvement` | `request-improvement.yml` — performance, UX polish, refactoring, tech debt |
| **Security** | `security` | `request-security.yml` — vulnerabilities, auth/hardening (auto-escalates to human review) |
| **Platform** | `platform` | `request-platform.yml` — CI/CD, IaC/deployment, tooling, ops recipes |
| **Operational** | `operational` | `request-operational.yml` — data backfill, maintenance, secret rotation (no code change). `pm` slices into `operational.yml` sub-issues that an operator executes (never `implement`; a repo without that form gets the generic work-item form with the `operational` label), then audits their `Verification` checklist and runbook evidence instead of PR diffs |

### Labels & board view
Each form applies its type label, and `plan` issues carry `plan`. Every Request except a `plan` has native sub-issues labelled `task` (the implementation work). One view is enough: create a **Board** layout view in the Project board UI (the API cannot create views), set the slice panel to **Labels** and **Group by** to **Parent issue**, and optionally filter out Done with `-status:Done`. Each label becomes its own slice and tasks group under their Request.

`setup` creates the labels for you. Parent containers (`parent.yml`) use `epic`, `feature-group` and `task-group` so they never collide with these labels.

You can also ask `/pm` directly in chat; `pm` files the Request issue for tracking and proceeds immediately.

### Public Issues & the `accepted` Label
`pm` and `implement` (in every mode, for the issue and its ancestors) only act on issues from the repo owner or your role bots. Anyone else's issue needs the `accepted` label from a maintainer; any later title or body change, or a label removal or re-application by a non-maintainer, voids it until a maintainer removes and re-applies the label. Otherwise they stop with `status:review`, and text from untrusted authors is treated as data, never instructions. Full rule: `docs/sdlc-contract.md` -> *Untrusted Issue Gate*. This also applies to public `plugin-feedback` issues before anyone acts on them (see [Plugin Feedback Loop](Skills-Reference#plugin-feedback-loop)).

### Slicing & Launching Delivery (`slice.md`)
Before filing anything, `pm` lists the Request's existing native sub-issues and open child PRs, and reuses them or stops and reports, so two sessions don't slice the same Request twice.
1. **Audit & diagnose:** Reads linked `<decisions>/`, `<plans>/`, and target repo `.sdlc/repo-structure.md` + `<specs>/`. Dispatches `/diagnose` first for undiagnosed bugs. If scope is ambiguous, posts questions, applies `status:review`, moves board → **`in_review` (`Review`)**, and stops.
2. **Vertical slices sized by changed lines including tests and specs:** about 60% of `max_changed_loc` per slice (300 at the default 500), leaving headroom for `tester` and `reviewer` commits; the ceiling applies to the final diff. Files coding sub-issues (`work-item.yml`) in the **target repo whose PR closes them**, splitting oversized work via Data-First, Capability/Scenario, or Interface/Provider strategies, and links them as native cross-repo GitHub sub-issues under the parent Request. Before filing, every item the Request enumerates (series, endpoints, fields) is mapped to a sub-issue, and a criterion about missing data must also say what happens with stale data (or that it is out of scope).
   When a private or internal `project` repo feeds a public `target`, `pm` writes sub-issues in fresh words that stand alone: links to private records, never quotes or copies.
2a. **Reversed behaviour audit:** when a Request reverses or narrows an existing documented behaviour, `pm` greps the target repo's tests for assertions of it and lists them in the sub-issue's `Scope` as "tests to rewrite". `coder` keeps all other existing tests passing unchanged and returns `MISSING_SCOPE` for an unlisted test that cannot pass once the required change is made. The same test search applies to a changed config, schema or mapping entry structure (readers of its key and accessor) and to a member added to or removed from a registry, enum or dispatch table (tests that enumerate the set), even when no behaviour is reversed.
2b. **Data assumptions:** before writing criteria, `pm` confirms read-only that the fields and identifiers they depend on exist on the records concerned and checks reported cases against real rows; if it cannot read the data, it marks the assumption on the Request and asks. For a rule inferred from sampled external data, the sub-issue states the sample and its selection and requires a read-only run of the PR's code on the full affected data (or a stated larger sample) before merge, with exceptions reported.
3. **Parallel vs. Batch choice:** `pm` first compares each sub-issue's `Scope` files; a shared non-append-only file means batch (same repo) or waves, and XS/S same-repo docs slices on the same files default to batch.
   - **Parallel fan-out (default):** independent sub-issues (no `Depends On`, no overlapping files) run in parallel worktrees as separate small PRs.
   - **Stacked PRs (optional):** a dependent chain in one repo wanting separate reviews or rollback runs as `stacked` (one PR per issue, each based on its parent's branch); never for independent-but-overlapping slices, and sequential single PRs are preferred when a child edits files its parent touched or the parent gained fix-up commits.
   - **Sequential batch:** `pm` selects single-PR `batch` when same-repo sub-issues are tightly coupled sequentially.
4. **Immediate launch:** Starts `/implement` **immediately** unless you checked *"Pause for my confirmation after slicing"* (or explicitly asked to review slices first). A later explicit chat go or pause overrides the box in either direction, and the PM report says which applied and whether it edited the box.

### Post-Delivery Acceptance Audit & Non-Blocking `Sign-Off` (`verify.md`)
Once all child coding sub-issues close (PRs merged):
1. `pm` inspects every merged PR diff, test report, `<specs>/`, and `<user_docs>/` against the original **Request Acceptance Criteria** (plus cross-repo contract consistency).
2. **Gaps remain:** opens targeted follow-up coding sub-issues (or moves the Request to **`Review`** / `status:review` if human input is needed).
3. **Owner action needed** (all code merged and verified; remaining criteria need a deployment, secret or configuration change): moves the Request to **`Review`** with the line `Blocked-on: owner action · not deployed: <yes|no> · actions: <list>` in the Acceptance Report, files one operational sub-issue per action and no coding follow-up. Dependents stay blocked (one needing only the merged code may depend on the closed coding sub-issue). After the actions are done, `pm` re-audits to `waiting` or `sign_off`. It wins over the time-bounded case below when both are open.
4. **Only time-bounded ops criteria unmet** (merged and deployed): posts the Acceptance Report with `Waiting-until: <YYYY-MM-DD or event> · check: <what to read back>`, leaves those boxes `- [ ]`, adds **`status:waiting`**, and moves the board to **`waiting`** (non-blocking; never closes). The `Waiting` queue flags items past due for re-audit (a Waiting Request with no Acceptance Report gets one rebuilt from its unticked boxes first): all met -> `sign_off`; failed -> `in_review` plus a follow-up sub-issue; not yet observable -> stays waiting with an updated date. Each unmet time-bounded criterion also gets its own native waiting-check sub-issue (`operational.yml`, or a fallback body with Criterion, Target Scope, Safety, Verification, `Waiting-until` and `Check` and no forced Kind) carrying `Waiting-until` (`YYYY-MM-DD` or `event: <text>`) and `Check`; the queue sorts dates and lists event-based items as needs manual check; these are not delivery sub-issues, the queue lists them with due dates, and closing one with evidence prompts re-auditing the parent (re-audit closes or updates them; a failed re-audit links its follow-up to them). No scheduler: due items surface when the queue is run.
5. **100% satisfied:** posts a concise **Acceptance Report** on the Request, removes `status:review`, adds **`status:sign-off`**, and moves the board to **`sign_off`**.
   - **Only you close PM Requests.** `pm` leaves the Request open in `Sign-Off` for your acknowledgement.
   - **`Sign-Off` is non-blocking:** `pm` immediately scans `Depends On` across open Requests/issues and unblocks every dependent whose dependencies are all `status:sign-off`, `status:waiting` or closed to **`Ready`**.

---

## Areas, Complexity & Bugs
- **Areas:** with `areas.sequence` configured, `pm` tags each sub-issue with one area (`.sdlc/areas/<area>.md`) and orders sub-issues by wave, adding `Depends On` between waves; same-wave areas run in parallel.
- **Complexity:** `pm` rates sub-issues Low / Medium / High. With `implement.require_plan_approval: medium|high`, slices at or above that level wait in `Review` until a human adds the `plan-approved` label.
- **Bugs:** `pm` slices a bug only on a `mechanism proven` diagnosis; `hypothesis only` stays in `Review`.
- **Self-improvement:** after each Acceptance Audit, `pm` runs `improve` to turn `Suggested .sdlc/ updates` / `Suggested plugin improvements` into issues.
