# Workflow Overview

**adlc** splits software delivery into **three loosely coupled layers** so you focus your attention on high-leverage **Requests** while letting dedicated agents handle coding, adversarial testing, two-axis review, and safe auto-merging.

---

## The Three Layers

### Layer 1 — Optional Upstream Discovery (`analyst`)
Use **`analyst`** only when an idea is diffuse, long-term, or needs exploration before you even know what to build:
- Manages a `plan` issue backed by a Hot/Cold `<plans>/active/<NN>-<slug>/` folder (≤ 80-line `0-plan_map.md`, append-only `log.md`, per-item files, and cold `artifacts/` for `.png`/`.html`/`.js` prototypes).
- Dispatches `brainstorm`, `research`, `prototype`, and `diagnose`.
- Records settled choices in unified immutable `<decisions>/YYYY-MM-DD-<slug>.md` (and optional evergreen `<user_docs>/`), then hands off structured **PM Requests** to Layer 2.
- **Bypassable:** clear features, bugs from operations, security fixes, and platform tasks skip `analyst` completely and enter directly at Layer 2 (`pm`).

### Layer 2 — Main Human Control Plane (`pm`)
**`pm`** is the layer you actually watch day-to-day (in the `project` repo in multi-repo mode, or the sole repo in `standalone` mode):
- Accepts **6 Request types**: `feature`, `bug`, `improvement`, `security`, `platform`, and `operational` (from you, `analyst`, an operator skill, or automated audits).
- For undiagnosed `bug` Requests (blank `Mechanism`), dispatches `diagnose` first.
- Slices each Request into vertical target-repo coding sub-issues (changed lines including tests and specs, sized to about 60% of `max_changed_loc` to leave headroom for `tester` and `reviewer` commits), links them as native cross-repo sub-issues, picks **parallel multi-worktree fan-out** (default) **sequential single-PR `batch`** (also chosen when sub-issues share non-append-only files), or optionally **`stacked`** PRs for a dependent chain wanting separate reviews, and launches Layer 3 **immediately** — pausing only if you checked the Slicing Gate or scope is ambiguous.
- Once all child coding PRs merge, `pm` runs a **Post-Delivery Acceptance Audit** against the Request's Acceptance Criteria and moves the Request to one of three terminal PM states:
  - **`Review` (`status:review` — blocking):** something needs your attention (escalated PR, ambiguity, unresolved gap, or an owner action such as a deployment or secret once all code is merged, reported as `Blocked-on: owner action`). Blocks downstream dependents; one needing only the merged code may depend on the closed coding sub-issue instead.
  - **`Sign-Off` (`status:sign-off` — non-blocking):** `pm` verified everything shipped cleanly. **Does not block downstream dependents** — they unblock to `Ready` immediately while the Request waits for you to acknowledge and close it.
  - **`Waiting` (`status:waiting` — non-blocking):** everything observable is verified and merged, but some criteria are ops observations bound to a date or event. The Acceptance Report carries `Waiting-until: <date or event> · check: <what to read back>`; each unmet criterion is also filed as a native waiting-check sub-issue carrying its own `Waiting-until` and `Check` (not a delivery sub-issue; closing one with evidence prompts a re-audit); `pm` re-audits when due (no scheduler: it surfaces in the `Waiting` queue) and moves it to `Sign-Off`, back to `Review`, or keeps it waiting.
- **Only you close PM Requests.**

### Layer 3 — Autonomous Delivery Loop (`implement` → `coder` + `tester` + `reviewer`)
Runs per coding sub-issue in isolated git worktrees with three dedicated fresh-context agents and separate GitHub App identities. Before briefing any agent it reads the base branch's CI state; what a red base does is set by `implement.on_red_base` (`stop` default, or `flag`). With GitHub Actions, a base head that has no CI is checked with the local quality gates first.
1. **`coder` agent (`identities.coder`):** Tracer-bullet TDD, lean `# why` docstrings, atomic modular `<specs>/` + `<user_docs>/` updates, fast local gates, opens PR.
2. **`tester` agent (`identities.tester`, for `S`/`M` issues):** Fresh context reading only Issue ACs + `<specs>/` + diff; writes adversarial/edge-case/integration tests to try to break the implementation, runs targeted tests and fast checks (leaving the full suite to CI, or running all `quality_gates.*` locally when no CI runs), pushes test commits, and posts a Test Verification Report on the PR. *(Skipped on tiny `XS` chores/docs.)*
3. **`reviewer` agent (`identities.reviewer`, max 3 rounds):** Fresh-context unified two-axis (**Standards + Spec**) review directly on the PR (incremental `last_reviewed_sha..HEAD` on rounds 2–3). Submits `REQUEST_CHANGES` (looping back to `coder`/`tester`) or real GitHub **`APPROVE`**.
4. **Autonomous merge with hard guardrails:** When `review.auto_merge.enabled: true`, `reviewer` squash-merges once approved, CI is green, and all threads are resolved — **unless** an Escalation Trigger fires (`security` / `breaking-change` / `needs-human-review` labels, > `max_changed_loc`, breaking contract, round-3 failure, or GitHub `.github/CODEOWNERS` matching sensitive paths), in which case the PR waits for you and `pm` moves the parent Request to **`Review`**.

---

## Human Intervention Matrix

| Situation | Autonomous? | What happens |
|---|---|---|
| Clear feature / improvement / platform Request | **Yes** | `pm` slices → parallel `coder`/`tester`/`reviewer` → PR auto-merges → `pm` Acceptance Audit → **`Sign-Off`** (non-blocking) for you to close (via **`Review`** first if an owner action is needed, then **`Waiting`** if criteria are time-bounded) |
| Normal bug Request (with or without diagnosis) | **Yes** | `pm` runs `diagnose` if needed → slices → autonomous fix + regression test + merge → **`Sign-Off`** |
| PR touches sensitive paths in `.github/CODEOWNERS` (`.github/`, `.sdlc/`, `CLAUDE.md`, `auth/`, `deploy/`) | **Escalated** | GitHub blocks merge until you approve; parent Request moves to **`Review`** |
| `security` / `breaking-change` Request or 3rd review round fails | **Escalated** | No auto-merge; parent Request moves to **`Review`** |
| You checked *"Pause after slicing"* or requirements are ambiguous | **Paused** | `pm` posts questions/slices and moves Request to **`Review`** |
| Closing any PM Request | **Always you** | `pm` never closes Requests; you close from `Sign-Off` |

---

## Ownership Matrix

| Surface | Owner | Bot Identity |
|---|---|---|
| `<plans>/` (`active/`, `archive/`, `artifacts/`), `plan` issues, `<decisions>/`, evergreen functional docs | `analyst` | `identities.analyst` |
| PM Requests (`Review` / `Sign-Off`), coding sub-issue slicing, sub-issue links, Acceptance Audits | `pm` | `identities.pm` |
| `src/`, unit tests, modular `<specs>/`, `<user_docs>/`, PR creation & feedback fixes | `coder` | `identities.coder` |
| Adversarial / edge-case / integration tests, PR Test Verification Reports | `tester` | `identities.tester` |
| Two-axis PR reviews, inline suggestions, `APPROVE` / `REQUEST_CHANGES`, autonomous squash-merge | `reviewer` | `identities.reviewer` |
| Closing PM Requests & approving `CODEOWNERS` / escalated PRs | **You** | Your GitHub account |
