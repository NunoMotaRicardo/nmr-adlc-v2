# Verify — Post-Delivery Acceptance Audit, Sign-Off, Waiting & Queue Triage

Verify that completed coding PRs fully satisfy their originating PM Request, move Requests to **`Sign-Off`** (non-blocking), **`Waiting`** (non-blocking, time-bounded ops criteria) or **`Review`** (blocking), unblock downstream dependents, and report what needs human attention.

## 1. Post-Delivery Acceptance Audit (Request-Level)
Triggered once all coding sub-issues of a Request are closed (PRs merged), or on demand:
1. Read the original Request (`gh issue view <req#>`) — especially **Request Acceptance Criteria**.
2. Inspect every child coding sub-issue and its merged PR diff(s) across all target repos. Intake children (labelled `plugin-feedback` or any of `self_improvement.intake_labels`, per `docs/sdlc-contract.md` -> *Plugin-Feedback Intake*) are not delivery sub-issues: skip them when checking that all sub-issues are done, but read them to confirm the shipped change addresses what they reported:
   - Waiting-check children (the native sub-issues filed in the Waiting branch below, recognised by their `Waiting-until:` line) are also not delivery sub-issues: skip them in the all-sub-issues-done check, and in the Sign-Off audit read each one as evidence for its criterion (closed with evidence matching its `Check` = met; open or closed without evidence = unmet).
   - Verify every Acceptance Criterion is demonstrably met by merged code + passing tests.
   - Verify normative `<specs>/` and user-facing `<user_docs>/` were updated in the PR(s) where applicable.
   - Verify cross-repo contract consistency (if one target repo altered a shared contract, did consuming repos adapt?).
   - Check whether an operational backfill (`operational.yml`) is needed for pre-existing data.
3. **Outcome:**
   - **Gaps remain (missing AC, broken cross-repo assumption, or missing spec/user doc):**
     - Do **not** move to `Sign-Off`. If the fix is clear, slice targeted follow-up coding sub-issues linked under the Request and launch `/implement`. If a human decision or escalation resolution is needed, comment with the exact gap, add label `status:review`, move board → `in_review` (**Review**, blocking), and stop.
   - **Only time-bounded ops observations unmet** (code merged/deployed, every observable criterion verified, remaining criteria need a date or event, e.g. "after the first nightly run"):
     - Tick the verified boxes as below; leave the time-bounded boxes `- [ ]` and name them.
     - Post the **Acceptance Report** with the machine-readable line `Waiting-until: <YYYY-MM-DD or event> · check: <what to read back>`.
     - File one native sub-issue of the Request per unmet time-bounded criterion (**waiting-check child**): the `operational.yml` form, or the generic fallback body (no operational form): headings `Criterion` (the Request criterion it covers), `Target Scope`, `Safety` (pre-conditions and rollback), `Verification`, `Waiting-until` and `Check`, with the `operational` and `task` labels and no `Kind` heading when the repo has no operational form (as in `slice.md` §2a). Each carries its own `Waiting-until: YYYY-MM-DD` or `Waiting-until: event: <text>` (no other format) and `Check: <what to read back>` lines, and names the criterion it covers. It is executed or closed by a human/operator with evidence, never by `/implement`. No scheduler is introduced.
     - Remove `status:review` / `status:sign-off` if present, add label **`status:waiting`**, and move board -> **`waiting`** (skipped silently if no board or no `waiting` option configured). **Never close the Request.** Run **Dependent Unblocking** (waiting is non-blocking). Do not close feedback children or invoke `improve` until the Request reaches `Sign-Off`.
   - **100% satisfied:**
     - **Tick the verified boxes first:** edit the Request body so each verified Acceptance Criterion is `- [x]`, leaving unmet or not-yet-observable ones `- [ ]` and naming them in the Acceptance Report (or in the `status:review` comment when gaps remain). Re-read the body afterwards and confirm no verified criterion is left unticked; do not move to `Sign-Off` until it checks out.
     - Post a concise **Acceptance Report** comment on the Request (merged PR links, verified ACs, updated specs/docs, any operational follow-up) including a `Boxes ticked: n/m` line (ticked criteria out of total).
     - Remove `status:review` if present, add label **`status:sign-off`**, and move board → **`sign_off`** (skipped silently if no board configured).
     - **Never close the Request issue** — leave closure to the user.
     - Close the feedback children: comment on each open intake sub-issue with the Request link and a one-line summary of what shipped, then close it as completed (`gh issue close <n> --reason completed`). If the shipped change does not cover one, say so in the Acceptance Report and leave it open for re-triage.
     - Run **Dependent Unblocking** below immediately.
     - Invoke the **`improve`** skill (when `self_improvement.mode` is not `off`) with the Request and its merged PRs so suggested `.sdlc/` updates and plugin improvements become issues. Include any resulting issue links in the Acceptance Report.

## 1a. Operational Requests (no PR diffs)
For `operational.yml` sub-issues, "done" is evidence, not a merge. Audit each closed sub-issue: every `Pre-conditions, Safety & Rollback` box checked, `Verification` read-back results match expected counts/values, and the action plus its undo reference are logged in the runbook (link it). Missing or mismatched evidence → gap (follow-up sub-issue, or `status:review` if a human decision is needed). Apply the same box rule to each sub-issue audited: tick the sub-issue's verified boxes (`- [x]`), leave unmet ones `- [ ]` and name them, then re-read the body to confirm none verified is left unticked. Outcome handling (`Sign-Off`, unblocking, `improve`) is identical to §1.

## 2. Dependent Unblocking (Non-Blocking `Sign-Off` / `Waiting` Rule)
Search open Requests and coding issues referencing the newly `Sign-Off` or `Waiting` Request or newly closed issue in `Depends On`:
- A dependency is **satisfied** per `docs/sdlc-contract.md` -> *Board States* (closed coding issue; PM Request closed, `status:sign-off` or `status:waiting`; `status:review` stays **blocking**).
- Any dependent whose `Depends On` refs are now all satisfied moves to **`ready`** (and reports `"unblocked"`).

## 3. Human Control-Plane View ("What needs my attention?")
Present four crisp, prioritized lists:
1. **`Review` queue (`status:review` — blocking, needs your input now):** escalated PRs (`CODEOWNERS`, `security`, round-3 failures), ambiguous Requests, or paused slicing gates.
2. **`Waiting` queue (`status:waiting` — non-blocking, time-bounded criteria):** list each Request with its `Waiting-until` value and `check`, and under it its open waiting-check children with their own due dates. Sort dated items ascending by `YYYY-MM-DD` and flag those whose date has passed as **due for re-audit**; list `event: <text>` items (no date to compare) in a separate **needs manual check** group, flagged due only once the event is reported. A waiting-check child closed with evidence is the prompt to re-audit its parent Request. Re-audit outcome: all met -> close the satisfied children and move to `sign_off` (swap label, tick boxes, normal Sign-Off steps); failed -> `status:review` / `in_review` plus a follow-up sub-issue linked to the affected children; not yet observable -> stay `waiting` and post the updated `Waiting-until` date in a new comment and update the affected children's `Waiting-until`. **No Acceptance Report with a `Waiting-until` line** (the label was set by another route or an earlier plugin version): rebuild the unmet criteria from the Request's unticked boxes, verify them directly (read-back per criterion), and post a fresh Acceptance Report with the `Waiting-until` line before or with the re-audit result; then continue with the outcome above. There is no scheduler; due items surface when this queue is run.
3. **`Sign-Off` queue (`status:sign-off` — non-blocking, ready for acknowledgement & close):** verified Requests with links to their Acceptance Reports.
4. **Next `Ready` Requests:** unblocked Requests ranked by priority (`security` → `bug` → milestone/phase → size).
