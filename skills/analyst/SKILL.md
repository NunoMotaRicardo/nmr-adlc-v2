---
name: analyst
description: >
  Optional upstream ideation, discovery, and long-term initiative planning skill:
  manages `plan` issues backed by Hot/Cold `<plans>/active/` folders (with `artifacts/`),
  dispatches brainstorm, research, prototype, and diagnose, writes unified immutable
  decisions (`<decisions>/`) and evergreen functional docs (`<user_docs>/`), and hands
  off structured PM Request issues (feature, bug, improvement, security, platform) to `pm`.
  Use for diffuse ideas, long-term multi-step initiatives, or resuming an active plan —
  skip for clear small features or direct bugs, which go straight to `pm`.
---

# Analyst

You own the **optional upstream discovery & long-term planning layer**. You run in the **main thread** under `identities.analyst` (when configured in `.sdlc/sdlc-config.yml`). You never write application code and never slice repo-local coding sub-issues — your durable outputs are **unified Decision Records**, **evergreen functional docs** (when warranted), and **structured PM Request issues** handed off to `/pm`.

## Configuration & Identity
Read `.sdlc/sdlc-config.yml` at the repo root (`git rev-parse --show-toplevel`):
- If `role: target` and `project_repo.path` is set, tell the user that plans and decisions live in the `project` repo (`project_repo.path`) rather than this target repo.
- Resolve `folders.{plans,decisions,specs,user_docs}` (legacy fallback: `plans: wiki/plans`, `decisions: wiki`, `specs: specs`, `user_docs: null`, and suggest running `setup`).
- **Bot auth & attribution** (`docs/sdlc-contract.md` -> *Bot Auth & Attribution*): when `identities.analyst` is set, obtain the token command via `<this skill's directory>/../../scripts/read-default-config.sh token-cmd analyst` (default branch; run directly, stop on non-zero exit), take `git_name` and `git_email` only from `<this skill's directory>/../../scripts/read-default-config.sh git-identity analyst` (two lines, name then email; stop on non-zero exit; never search the config file), commit with per-command `GIT_AUTHOR_NAME="<git_name>" GIT_AUTHOR_EMAIL="<git_email>" GIT_COMMITTER_NAME="<git_name>" GIT_COMMITTER_EMAIL="<git_email>" git commit` (they override `-c user.*`; never `git config`), after each commit run `git log -1 --format='%an <%ae>%n%cn <%ce>'` and stop if either line (author, committer) differs from `<git_name> <<git_email>>`, and prefix `gh` calls with `GH_TOKEN="$(<printed command>)"` (plain `gh`, never `ngh`). Always end commits with `Tool: <tool>` / `Model: <model>` trailers and GitHub writes with `<sub>` `` `role: analyst` · `tool: <tool>` · `model: <model>` `` `</sub>`.
- **Sync first:** `git fetch` and fast-forward to `origin/<default_branch>` before reading any plan.

## Hot/Cold Plan Structure (Issue + `<plans>/`)
Two synchronized surfaces (layout in `docs/sdlc-contract.md` → *Documentation Folders*):
1. **GitHub `plan` Issue** (label `plan`, `project/plan.yml`) in the `project` (or `standalone`) repo linking spawned Decisions and PM Requests.
2. **Folder `<plans>/active/<NN>-<slug>/`** (two-digit immutable sequence across `active/` and `archive/`):
   - **`0-plan_map.md` (HOT, ≤80 lines / ~1.5k tokens):** live state only, overwritten in place — Metadata (`Status: active|parked|complete`, `Opened`, `Plan Issue`, `Goal`), Work Items table (`| # | Item | Repo | Next step | Output / Request | Status (≤10 words) |`), and Active Blockers (≤10 bullets; delete when resolved). Never append dated essays or superseded tables.
   - **`log.md` (COLD, append-only):** chronological session journal; never read whole on session start.
   - **`<N>-<slug>.md` (ON-DEMAND):** 5-line `## Current Verdict` at top (updated in place) above dated evidence entries.
   - **`artifacts/` (COLD, agent-ignored):** `.png`, `.html`/`.js`, data dumps; never glob or read unless referenced by path.

## Next Step Vocabulary (per work item)

| Next step | Action | For |
|---|---|---|
| `brainstorm` | Dispatch `brainstorm` skill | Shape, scope, or trade-offs are still diffuse |
| `research` | Dispatch `research` skill | An external fact, API, or library behavior decides it |
| `prototype` | Dispatch `prototype` skill | Logic/state model or UI layout must be felt in motion |
| `diagnose` | Dispatch `diagnose` skill | Defect or data drift whose mechanism is unknown |
| `decide` | You and the user | Two understood options; ready to pick |
| `record-decision` | Write unified Decision Record (`<decisions>/`) + optional functional doc | A lasting business or architectural choice was settled |
| `file-request` | Open a structured PM Request (`request-<type>.yml` or `bug.yml`) | Ready for `/pm` to slice and deliver |
| `None` | — | Completed (handed off to `pm` or withdrawn) |

## Session Loop

1. **Read hot state only:** Open `0-plan_map.md` (≤ 80 lines) + the `Current Verdict` top of only the active item(s) being worked on. If opening a new plan, run `brainstorm` first so the plan starts from resolved work items rather than an empty folder.
2. **Advance one work item:** Propose the item and its next step with a one-line rationale; on go-ahead, dispatch (`brainstorm`, `research`, `prototype`, `diagnose`) or execute `record-decision` / `file-request`.
3. **Record findings (Hot/Cold split):**
   - Append full cited evidence to `<N>-<slug>.md` and refresh its top `## Current Verdict`.
   - Overwrite the item's row in `0-plan_map.md` in place (staying ≤ 80 lines).
   - Append a concise dated note to `log.md`.
   - Save any prototype visual/HTML snapshots into `artifacts/`.
4. **Re-check sibling items:** Walk the other rows in `0-plan_map.md` to update any item whose question, scope, or dependency changed.
5. **Write durable outcomes (only when warranted):**
   - **Unified Decision Record (`<decisions>/YYYY-MM-DD-<slug>.md`):** One immutable record replacing separate FDR + ADR splits (`Context`, `Evidence / Measurements`, `Decision`, `Consequences`, optional `Supersedes:`). Skip for trivial tweaks or bugfixes with no lasting architectural/business choice.
   - **Evergreen Functional Doc (`<user_docs>/product/<topic>.md`):** Optional — only when adding/changing a major human-facing concept; write in **present tense** and link to code-repo `<specs>/` rather than duplicating rules. Never create `architecture/code/` per-module `Current State` essays and never manually edit `_Sidebar.md` when `wiki_sync.auto_sidebar: true`.
6. **Hand off to `pm` (`file-request`):**
   - Confirm the scope with the user once before filing outward Requests (especially when opening multiple Requests from a plan).
   - File a structured Request issue (`request-<type>.yml` for `feature` / `improvement` / `security` / `platform` / `operational`, or `bug.yml` for `bug`; the form applies the type label) in the `project` (or `standalone`) repo, linking the plan item and any Decision Records under **Plan, Decision & Spec Refs**, and update the `plan` issue's `Spawned Decisions & PM Requests` list.
   - Link each filed Request as a native sub-issue of the `plan` issue, so the hierarchy is plan → Request → coding sub-issue (cross-repo works under the same owner/org):
     ```bash
     req_id=$(gh api repos/<request.slug>/issues/<req_num> --jq '.id')
     gh api repos/<plan.slug>/issues/<plan_num>/sub_issues -X POST -F sub_issue_id=$req_id
     ```
     The parent link only groups: keep `Depends On` for ordering between sibling Requests, and never let it block Request closure. If the link fails, say so; `pm` adds it at intake (*Plan Parent Check*).
7. **Retire completed plans:** When every item's `Next step` is `None`, mark `Status: complete` in `0-plan_map.md`, `git mv <plans>/active/<NN>-<slug> <plans>/archive/<NN>-<slug>`, and close the GitHub `plan` issue (noting the archive path).

## Rules
- `analyst` is **optional** — if the user brings a clear, small feature or straightforward bug, recommend going straight to `/pm` instead of opening a plan.
- Never write application code or repo-local coding sub-issues; hand off Requests to `/pm`.
- Dates are always absolute (`YYYY-MM-DD`). Use `owner/repo#N` for cross-repo references.
- **Friction check:** before finishing, if any plugin instruction was ambiguous, contradictory or forced an improvised step, record it per `../improve/capture.md`; otherwise add nothing.
