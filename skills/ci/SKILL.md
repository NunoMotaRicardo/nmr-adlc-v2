---
name: ci
description: >
  Run the repo's agent CI on demand: executes the CI steps configured in `ci.*` (read from
  the default branch) in a throwaway container on a PR's head SHA and posts the commit status
  and a results comment, or runs them on a local ref and reports in text. Use for "/ci <PR>",
  re-running CI after a human push, or checking a branch, when `ci.provider: agent`.
---

# CI

You are a thin orchestrator for the fresh-context **`ci` agent** (`<this skill's directory>/../../agents/ci.md`; where subagents are unsupported, run its brief inline after re-reading that file). It replaces GitHub-hosted CI when the repo sets `ci.provider: agent` (`docs/sdlc-contract.md` -> *Agent CI*).

## Inputs
- A PR number (`/ci 42`), `baseline` (`/ci baseline`: run on the default branch head and post only the commit status, used when the base CI state is `none`), or a local branch/SHA for a text-only run (`/ci my-branch`). The keyword `baseline` wins even if a local branch has that name; pass such a branch as a full ref (`refs/heads/baseline`). If missing, use the open PR for the current branch (`gh pr view --json number`); none → ask.

## Process
1. `.sdlc/sdlc-config.yml` missing → stop and tell the user to run `setup`. Read `ci.provider` via `<this skill's directory>/../../scripts/read-default-config.sh config` (stop on failure). Not `agent` → say CI runs on GitHub for this repo and show `gh pr checks <PR>` instead; stop.
2. `baseline`: skip the author check (merged code on the default branch) and brief `ci` with `baseline`; relay the status. Otherwise, a PR whose author is not a trusted author (repo owner or a configured `identities.*` bot; `docs/sdlc-contract.md` -> *Untrusted Issue Gate*): tell the user the PR runs untrusted code on this machine, inside the container, show its head SHA and author, and continue only on their explicit yes for that SHA. Pass "user confirmed `<sha>`" in the brief.
3. Spawn `ci` with the PR number (or ref), repo root, and `plugin_root` (`<this skill's directory>/../..`). **Fallback:** if the host loads plugin agents read-only or `ci` returns `CI_NO_SHELL`, run `agents/ci.md` inline or in a command-capable subagent with the same brief and rules (per-command `GH_TOKEN`, pinned SHA, container only).
4. Relay the result in one or two lines: status and failing steps with the comment link and retained log directory, or `NEEDS_CONFIRMATION` / `MISSING_SCOPE` / `CI_NO_SHELL` (use the fallback in step 3) / engine unavailable with what to fix (run the `ci-setup` skill, which checks the engine and fills `ci.*`).

## Recovery
A `pending` status with no run behind it (reboot, killed session) is stale: re-run `ci` on the PR (`/ci <PR>`). The agent finds no queued step and no running CI container for that head SHA, overwrites the status and runs again; a killed run posts a final `error` status when it still can.

## Rules
- Never fix failures here; fixes go through `implement` (`pr-feedback.md`) or the PR author.
- Never run an untrusted PR without the user's yes in this conversation for that exact SHA.
- A SHA with no PR (default-branch baseline run) gets the commit status only: no PR comment and no commit comment, so `ci` never needs more than `Commit statuses` and `Pull requests` permissions.
