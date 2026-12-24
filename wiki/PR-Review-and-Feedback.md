# PR Review & Feedback

In **adlc** v2, internal review and external GitHub PR review are unified into a single fresh-context **`reviewer` agent** (`agents/reviewer.md`, acting under `identities.reviewer`) paired with the **PR Feedback Loop** (`skills/implement/pr-feedback.md`).

You can let `implement` drive this automatically on every PR, or invoke `/pr-review` manually on any branch or PR for an ad-hoc review (auto-merge defaults to **off** on manual `/pr-review`).

---

## Part 1: Unified Two-Axis Review (`agents/reviewer.md`)

### Round 1 (Full Diff) vs. Rounds 2–3 (Incremental Re-Review)
- **Round 1:** Audits `<default_branch>...HEAD`, verifying post-image line anchors before posting.
- **Rounds 2–3:** Audits **only `<last_reviewed_sha>..HEAD`** plus verification of previously open review threads — slashing context tokens on fix cycles.

### Two Strictly Separate Axes
1. **Standards:**
   - **Hard violations:** breaches of `CLAUDE.md`/`AGENTS.md` non-negotiables, `<specs>/` invariants/layering, security/secret leaks, missing `<specs>/` or `<user_docs>/` updates, ceremonial docstring bloat duplicating types, or missing test coverage.
   - **Judgement calls:** Fowler's 12 code smells (*Mysterious Name*, *Duplicated Code*, *Feature Envy*, *Data Clumps*, *Primitive Obsession*, *Repeated Switches*, *Shotgun Surgery*, *Divergent Change*, *Speculative Generality*, *Message Chains*, *Middle Man*, *Refused Bequest*) — repo standards always override.
   - Lint, format, types, SAST, and tests are verified via CI checks (state read with `scripts/adlc-base-ci-state`, which prints `pass`, `fail`, `pending` or `none` for either `ci.provider`) so `reviewer` spends its budget on design, contracts, and intent.
2. **Spec:**
   - **`missing`** — Acceptance Criterion or spec requirement missing or partial.
   - **`scope-creep`** — Unrequested behavior outside the issue's scope.
   - **`wrong`** — Requirement implemented contrary to the issue or `<specs>/`.

### Review Events & Autonomous Merge Guardrails
`reviewer` builds one atomic GitHub PR review via `jq` on the full 40-character head SHA, with inline anchored comments for Critical and Warning findings and ```` ```suggestion ```` blocks (only for clean single-location edits). Info findings go in the review body only: every inline comment opens a thread, and an unresolved thread blocks auto-merge. That includes Warnings that do not block approval: after such an approval, `implement` runs the PR feedback loop to fix or decline them before the merge gate.
- **`REQUEST_CHANGES`:** ≥ 1 hard Standards violation, ≥ 1 `missing`/`wrong` Spec finding, or failing CI.
- **`APPROVE`:** zero blocking findings on both axes, CI green/passing, and `identities.reviewer` is a **distinct** GitHub App from the PR author. *(If running without a separate reviewer bot, submits `COMMENT` because GitHub forbids self-approval.)*

When `review.auto_merge.enabled: true` and `APPROVE` is submitted, `reviewer` squash-merges (`gh pr merge --squash --auto --delete-branch`) **only if zero Escalation Triggers fire**:
- PR/issue carries a label in `review.auto_merge.escalate_labels` (`security`, `breaking-change`, `needs-human-review`).
- Diff exceeds `implement.max_changed_loc` (when `implement.changed_loc_include` is set only matching paths count; paths matching `implement.changed_loc_exclude` are then not counted; only those keys are read, prose overrides are ignored, and the escalation note prints the counted figure and the globs applied).
- Breaking cross-repo contract change in `<specs>/`.
- **`.github/CODEOWNERS`** gate, checked mechanically: `reviewer` reads `reviewDecision` and `mergeStateStatus`, matches the changed paths against CODEOWNERS and lists them; `REVIEW_REQUIRED` with auto-merge set returns `ESCALATED`.
- Any unresolved review thread (including external bots in `review.bots`).
- Round 3 still failing.

**Auto-merge already enabled** on the PR: before approving, the reviewer checks it. If someone else enabled it with another merge method, or a trigger fires, the reviewer posts `COMMENT` instead of approving, leaves auto-merge on and returns `ESCALATED` naming who enabled it, the method and the reason. If the reviewer's own identity enabled it, it disables it and carries on.

Any trigger stops auto-merge and notifies `pm` to move the parent Request to **`Review`** (`status:review`).

### Flaky CI and integration-only merges
- **A failed job unrelated to the diff** (with GitHub CI): the reviewer re-runs the failed jobs once and returns `CI_RERUN`; `implement` waits for the checks and reviews again. Re-running needs the optional `Actions: R/W` on the reviewer App; without it the reviewer returns `CI_RERUN_NEEDED` and you are asked to re-run the job. Still red after one re-run → escalated with the job link.
- **Approval dismissed by merging the default branch in** (a conflict after a sibling PR merged first): the reviewer compares the PR's own change before and after the merge, reviews only the conflict hunks, approves again and re-enables auto-merge. This does not count as a review round.

---

## Part 2: PR Feedback Loop (`skills/implement/pr-feedback.md`)

Handles comments from `reviewer`, external bots (`review.bots`), or humans in one pass:
1. **Verify every claim against real code & `<specs>/`** — take nothing on faith; classify as confirmed blocking, confirmed non-blocking, out-of-scope/unreachable, or not a bug.
2. **Fix confirmed bugs via `coder` + `tester`** — failing-first regression test per fix + atomic `<specs>/`/`<user_docs>/` updates, pushed without force-pushing or rebasing.
3. **Reply inline & resolve every thread** — commit SHA + regression test for fixes, concise rationale for declines, followed by GraphQL `resolveReviewThread` and merge-conflict resolution if needed.
4. **Track out-of-scope debt** — file an `improvement` PM Request for real untracked debt.
5. **Trigger incremental re-review** — spawns `reviewer` over `last_reviewed_sha..HEAD` to confirm fixes and submit `APPROVE` (+ auto-merge if eligible).

---

## Severity Scale & Local Reviews
Every finding is tagged `[Critical|Warning|Info][Standards|Spec]` (Spec findings add `missing` / `scope-creep` / `wrong` / `underspecified`). **Critical** blocks (`REQUEST_CHANGES`); **Warning** should be fixed but does not block; **Info** never blocks. The Spec axis is mandatory whenever Acceptance Criteria exist — a PR with none gets a visible `underspecified` Warning instead of a silent skip. A required read-only run on the affected data (rules inferred from a sample) with no evidence on the PR is a Warning, not a `missing` Critical, anchored inline so its open thread blocks auto-merge. With no open PR, `/pr-review` prints the same report in text (read-only). After changes touching authentication, authorization, data access, tenancy, secrets or external input, the reviewer adds an Info suggestion to run `/security` (never a gate).
