# Verify — Post-Delivery Acceptance Audit, Sign-Off & Queue Triage

Verify that completed coding PRs fully satisfy their originating PM Request, move Requests to **`Sign-Off`** (non-blocking) or **`Review`** (blocking), unblock downstream dependents, and report what needs human attention.

## 1. Post-Delivery Acceptance Audit (Request-Level)
Triggered once all coding sub-issues of a Request are closed (PRs merged), or on demand:
1. Read the original Request (`gh issue view <req#>`) — especially **Request Acceptance Criteria**.
2. Inspect every child coding sub-issue and its merged PR diff(s) across all target repos. Children labelled `plugin-feedback` are not delivery sub-issues: skip them when checking that all sub-issues are done, but read them to confirm the shipped change addresses what they reported:
   - Verify every Acceptance Criterion is demonstrably met by merged code + passing tests.
   - Verify normative `<specs>/` and user-facing `<user_docs>/` were updated in the PR(s) where applicable.
   - Verify cross-repo contract consistency (if one target repo altered a shared contract, did consuming repos adapt?).
   - Check whether an operational backfill (`operational.yml`) is needed for pre-existing data.
3. **Outcome:**
   - **Gaps remain (missing AC, broken cross-repo assumption, or missing spec/user doc):**
     - Do **not** move to `Sign-Off`. If the fix is clear, slice targeted follow-up coding sub-issues linked under the Request and launch `/implement`. If a human decision or escalation resolution is needed, comment with the exact gap, add label `status:review`, move board → `in_review` (**Review**, blocking), and stop.
   - **100% satisfied:**
     - **Tick the verified boxes first:** edit the Request body so each verified Acceptance Criterion is `- [x]`, leaving unmet or not-yet-observable ones `- [ ]` and naming them in the Acceptance Report (or in the `status:review` comment when gaps remain). Re-read the body afterwards and confirm no verified criterion is left unticked; do not move to `Sign-Off` until it checks out.
     - Post a concise **Acceptance Report** comment on the Request (merged PR links, verified ACs, updated specs/docs, any operational follow-up) including a `Boxes ticked: n/m` line (ticked criteria out of total).
     - Remove `status:review` if present, add label **`status:sign-off`**, and move board → **`sign_off`** (skipped silently if no board configured).
     - **Never close the Request issue** — leave closure to the user.
     - Close the feedback children: comment on each open `plugin-feedback` sub-issue with the Request link and a one-line summary of what shipped, then close it as completed (`gh issue close <n> --reason completed`). If the shipped change does not cover one, say so in the Acceptance Report and leave it open for re-triage.
     - Run **Dependent Unblocking** below immediately.
     - Invoke the **`improve`** skill (when `self_improvement.mode` is not `off`) with the Request and its merged PRs so suggested `.sdlc/` updates and plugin improvements become issues. Include any resulting issue links in the Acceptance Report.

## 1a. Operational Requests (no PR diffs)
For `operational.yml` sub-issues, "done" is evidence, not a merge. Audit each closed sub-issue: every `Pre-conditions, Safety & Rollback` box checked, `Verification` read-back results match expected counts/values, and the action plus its undo reference are logged in the runbook (link it). Missing or mismatched evidence → gap (follow-up sub-issue, or `status:review` if a human decision is needed). Apply the same box rule to each sub-issue audited: tick the sub-issue's verified boxes (`- [x]`), leave unmet ones `- [ ]` and name them, then re-read the body to confirm none verified is left unticked. Outcome handling (`Sign-Off`, unblocking, `improve`) is identical to §1.

## 2. Dependent Unblocking (Non-Blocking `Sign-Off` Rule)
Search open Requests and coding issues referencing the newly `Sign-Off` Request or newly closed issue in `Depends On`:
- A dependency is **satisfied** when:
  - Coding sub-issue → state is `CLOSED` (`done`).
  - PM Request → state is `CLOSED` **OR** carries label `status:sign-off` / board status `sign_off`. *(A Request in `status:review` remains **blocking**!)*
- Any dependent whose `Depends On` refs are now all satisfied moves to **`ready`** (and reports `"unblocked"`).

## 3. Human Control-Plane View ("What needs my attention?")
Present three crisp, prioritized lists:
1. **`Review` queue (`status:review` — blocking, needs your input now):** escalated PRs (`CODEOWNERS`, `security`, round-3 failures), ambiguous Requests, or paused slicing gates.
2. **`Sign-Off` queue (`status:sign-off` — non-blocking, ready for acknowledgement & close):** verified Requests with links to their Acceptance Reports.
3. **Next `Ready` Requests:** unblocked Requests ranked by priority (`security` → `bug` → milestone/phase → size).
