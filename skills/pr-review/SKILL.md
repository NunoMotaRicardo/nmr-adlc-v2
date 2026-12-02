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
2. Verify the diff is non-empty (`git diff <fixed-point>...HEAD --stat`) and resolve any open PR for the branch (`gh pr list --head <branch>`).
3. Delegate to **`agents/reviewer.md`** in a fresh subagent context (or run inline as an isolated phase re-reading `agents/reviewer.md` where subagents aren't supported), passing the PR number (or read-only mode if none), fixed point / `last_reviewed_sha`, and any spec pointer.
   - Note: when invoked manually via `/pr-review` outside `/implement`, pass **`auto_merge: off`** unless the user explicitly asked to merge on approval.
4. Relay the review URL (or text report if read-only), inline comment count, and submitted event (`COMMENT`, `REQUEST_CHANGES`, or `APPROVE`).
