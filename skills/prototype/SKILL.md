---
name: prototype
description: >
  Build throwaway code in an isolated worktree to answer one design question (logic/state
  model or UI layout), optionally saving visual/HTML snapshots to the plan's artifacts/
  folder, then keep the answer + decision record and delete the code worktree.
---

# Prototype

A prototype is **throwaway code that answers one design question**. The code branch never merges to `default_branch`; only the answer, a unified Decision Record (if a design was settled), and optional visual/HTML snapshots survive.

Resolve folder paths from `folders.{plans,decisions,specs,user_docs}` in `.sdlc/sdlc-config.yml` (legacy fallback: `.sdlc/repo-structure.md` Folders table). In a `target` repo, read `project_repo.path` to locate `<plans>/` and `<decisions>/`.

## The Worktree

Read `.sdlc/sdlc-config.yml` at the repo root for `prototype.{worktree_path,branch}` and `default_branch` — if missing, stop and tell the user to run `setup`. Confirm the worktree parent directory is gitignored (`git check-ignore <dir>`); ask before touching `.gitignore`.

```bash
git worktree add <prototype.worktree_path> -b <prototype.branch> <default_branch>
cd <prototype.worktree_path>
```

Run the dependency-install step from `.sdlc/tooling.md` before running anything. Repo coding conventions and tests do not apply inside a throwaway prototype — speed of learning is the point.

### What Survives the Worktree
- **The verdict** → returned to `/analyst` (recorded in `<plans>/active/<NN>-<slug>/<N>-<slug>.md`).
- **A validated design** → recorded as a dated Decision Record in `<decisions>/YYYY-MM-DD-<slug>.md` via `/analyst`. Never `<specs>/` (specs stay tied to shipped code and are updated by `coder` in the implementing PR).
- **Optional visual/interactive snapshots** → screenshots (`.png`) or standalone HTML/JS mockups worth keeping for the human record may be copied into `<plans>/active/<NN>-<slug>/artifacts/` in the `project` (or `standalone`) repo before removing the worktree. These stay cold (never auto-read by agents).
- **Real production code** is written later from a PM Request → coding sub-issue via `/implement`. Never promote prototype branches.

Once the worktree stops teaching you anything, clean it up: `git worktree remove <prototype.worktree_path>` and delete the branch.

## Pick a Branch
- **"Does this logic, state model, or data shape feel right?"** → [LOGIC.md](LOGIC.md) (tiny pure-logic interactive terminal app).
- **"What should this look like?"** → [UI.md](UI.md) (3 structurally different layout variants with a `?variant=` floating switcher, preferring an existing route).

If genuinely ambiguous and the user isn't reachable, default by code location (service/model/storage → Logic; page/component → UI) and state the assumption.

## Rules for Both
1. **One command to run** from the worktree.
2. **No persistence, never touch real stores.** State lives in memory or reads from a read-only backup/copy.
3. **Skip the polish.** No tests, no error handling past runnability, no abstractions.
4. **Surface the full relevant state** after every action or variant switch.

## When Done
Capture the **question**, the **answer/verdict**, and any saved `artifacts/` paths, and hand them to `/analyst` (or leave in `NOTES.md` on the branch if unattended) so the verdict and any settled Decision Record are recorded before the worktree is removed.

**Friction check:** before finishing, if any plugin instruction was ambiguous, contradictory or forced an improvised step, record it per `../improve/capture.md`; otherwise add nothing.
