---
name: pr-review
description: >
  Standalone entrypoint to run the unified two-axis reviewer agent (Standards + Spec)
  on any branch, PR, or diff since a fixed point. Publishes one real GitHub PR review
  with inline anchored comments and suggestions under identities.reviewer (or prints
  a read-only report in text when no open PR exists).
---

# PR Review

You are a thin orchestrator that invokes the fresh-context **`reviewer` agent** (`<this skill's directory>/../../agents/reviewer.md`) on demand — useful for ad-hoc reviews of manual branches, external PRs, or work-in-progress changes outside the `/implement` loop.

## Inputs
- A fixed point (commit SHA, branch, tag, or `default_branch`) or a PR number (e.g. `/pr-review 42`, `/pr-review main`). If missing, ask.
- Optional explicit issue number or spec pointer.
- Optional `last_reviewed_sha` if requesting an incremental re-review.

## Process
1. Read `.sdlc/sdlc-config.yml` at `git rev-parse --show-toplevel` for `github.slug` and `default_branch` (if missing, stop and tell the user to run `setup`).
   When `identities.reviewer` is configured, the reviewer agent obtains its token command only via `<this skill's directory>/../../scripts/read-default-config.sh token-cmd reviewer` (default-branch config; stops on non-zero exit). Use plain `gh` for these calls, never a generic `gh` wrapper such as `ngh` from user-level instructions: it overwrites `GH_TOKEN`, so the call runs as the wrong identity without failing.
2. Verify the diff is non-empty (`git diff <fixed-point>...HEAD --stat`) and resolve any open PR for the branch (`gh pr list --head <branch>`).
3. Delegate to **`agents/reviewer.md`** in a fresh subagent context (or run inline as an isolated phase re-reading `agents/reviewer.md` where subagents aren't supported), passing the PR number (or read-only mode if none), fixed point / `last_reviewed_sha`, and any spec pointer.
   - Note: when invoked manually via `/pr-review` outside `/implement`, pass **`auto_merge: off`** unless the user explicitly asked to merge on approval.
   - Handle a non-review result per `docs/sdlc-contract.md` -> *Reviewer Results*: on `CI_MISSING` (agent CI, no status on the head SHA) offer to run the `ci` skill, then re-run the review; on `CI_RERUN` tell the user a job unrelated to the diff was re-run and re-run the review once checks finish; on `CI_RERUN_NEEDED` ask the user to re-run the linked job first; on `ESCALATED` relay the reason and job link and stop.
4. Relay the review URL (or text report if read-only), inline comment count, per-severity finding counts (Critical / Warning / Info), and submitted event (`COMMENT`, `REQUEST_CHANGES`, or `APPROVE`).

## Local (no-PR) review mode
When no PR exists for the branch, the reviewer runs read-only: same two axes, same severity scale, same finding format, printed as text; no GitHub review is posted and nothing is merged. Spec source falls back to an explicit issue/spec pointer; if none, the report carries the visible `underspecified` Warning. A Critical finding corresponds to what would be `REQUEST_CHANGES` on a PR; zero Critical to `APPROVE`.

**Friction check:** before finishing, if any plugin instruction was ambiguous, contradictory or forced an improvised step, record it per `../improve/capture.md`; otherwise add nothing.
