---
name: setup
description: >
  Configure or migrate a repository for the v2 .sdlc/ contract: choose repo role
  (standalone, project, or target), write .sdlc/ (sdlc-config.yml with folders,
  repo-structure.md, quality-gates.md, tooling.md, optional repos.yml / project_repo),
  install role-appropriate GitHub Issue Forms and PR template, and optionally mirror
  user_docs to the GitHub Wiki. Use on first use in a repo, when another skill reports
  the repo is "not configured" or `.sdlc/sdlc-config.yml` is missing, when migrating
  from v1 `.sdlc/` layouts, or when the user asks to set up, initialise or reconfigure, or to install, update or
  check the role bots and `adlc-bot-token`.
---

# Setup

You create or migrate the per-repo `.sdlc/` contract and companion `.github/` templates. You run in the **main thread**, interactively.

Before starting, read:
- `<this skill's directory>/../../docs/sdlc-contract.md` (the normative contract)
- `<this skill's directory>/../../templates/sdlc/` (config and doc templates)
- `<this skill's directory>/../../templates/github/` (role-specific GitHub Issue Forms and PR template)

(`<this skill's directory>` is the folder containing this file; `../../` is the plugin root.)

## Modes
- **Create / migrate** (default): the full flow below.
- **Update** (`/setup update`, or invoked by `improve`/`implement` for a `self-improvement` issue): edit existing `.sdlc/` files **in place and minimally** from a stated suggestion. Never delete existing facts without human confirmation; mark each change `<!-- Updated: YYYY-MM-DD — reason -->`; keep hot files small (push detail to `<specs>/`); never edit plugin skills. Output is a normal working-tree change for the usual PR path — never auto-committed.
- **Bots** (`/setup bots`): run only [Bot identities](#bot-identities), for the current repo and, for `role: project`, every managed repo checked out beside it.
- **Verify** (`/setup verify`): compare `.sdlc/` against the codebase (commands still run, areas still exist, paths valid) and list stale facts as proposed updates (including a bot helper or link that differs from [Bot identities](#bot-identities), and any role that fails to mint a token); change nothing.

## Rules
- **Never read tokens from files** or ask for them, and never print a token or a private key. Use `gh` as already authenticated.
- **Never commit or push.** Leave everything as uncommitted working-tree changes.
- **Never overwrite or delete an existing file without asking.** For each existing target, offer: skip, show a diff of what would change, or overwrite.
- Ask **one question at a time**, each with your recommended answer first; accept "yes" as taking it.
- Do not invent values; every value comes from detection or the user. Keep the templates' comments in what you write.

## Steps

### 1. Detect the repo and choose `role`
Inspect the current checkout:
- Root: `git rev-parse --show-toplevel`. Not a git repo → stop and say so.
- Default branch: `git symbolic-ref --short refs/remotes/origin/HEAD` (strip `origin/`), else `gh repo view --json defaultBranchRef -q .defaultBranchRef.name`.
- Owner/repo: `gh repo view --json owner,name -q '.owner.login + "/" + .name'`, else parse `git remote get-url origin`. No remote → ask the user for the slug.
- Existing `.sdlc/` (note whether `sdlc-config.yml` already has `role` and `folders`, or is a v1 layout with a Folders table in `repo-structure.md`), `CLAUDE.md`/`AGENTS.md`, `.github/` (workflows, existing `ISSUE_TEMPLATE/`, `pull_request_template.md`), and candidate documentation folders: `plans/`, `decisions/`, `specs/`, `docs/`, `wiki/`, `doc/`, `documentation/`, plus any folder holding `plans/`, `product/`, `architecture/`, `adr/`, or `fdr/`.
- Sibling checkouts (`../`) for any neighboring repo carrying `.sdlc/repos.yml` that lists this repo.

Report what you found, then confirm one at a time:
1. `default_branch` and `github.{owner,repository,slug}`.
2. **`role`** (`standalone` | `project` | `target`):
   - Existing `.sdlc/repos.yml` or code-free umbrella layout → recommend `project`.
   - A sibling repo's `.sdlc/repos.yml` already lists this repo → recommend `target` (and note the sibling as `project_repo`).
   - Otherwise → recommend `standalone` (mentioning that `project` + `target` is recommended for growing or multi-repo systems).
3. **Multi-repo wiring (by role):**
   - **`role: target`** — confirm `project_repo.slug` and `project_repo.path` (e.g. `../<project-repo>`), verifying whether the sibling checkout exists.
   - **`role: project`** — build `.sdlc/repos.yml` from the template: one entry per managed repo (`name`, `owner`, `clone_url`, `path` as sibling directory, `role: target | tooling`, optional `kind: code | operations | infra | docs`, `notes`). Remind the user that each `target` repo needs its own `.sdlc/` (`role: target` + `project_repo`) and missing sibling checkouts must be cloned by hand.
   - **`role: standalone`** — omit both `repos.yml` and `project_repo`.
4. **Visibility pairing** (`project` and `target` only; `standalone` has none): read the project repo's and each target repo's visibility with `gh repo view <slug> --json visibility -q .visibility`; unreadable → ask the user. A `PRIVATE` or `INTERNAL` project with a `PUBLIC` target: say that sub-issues, PRs and commits in the target will be public, and offer to record this rule in both repos' agent instructions (`AGENTS.md`, else `CLAUDE.md`; a missing sibling checkout is left to the user), written in step 9 without naming the private repo in the public one: "A private project repo feeds a public target repo, so target sub-issues, PRs and commits are public. Write them in fresh words that stand alone: links to private records are allowed, quotes and copies are not."

### 2. Choose the four documentation folders (`folders` in `sdlc-config.yml`)
Every documentation path lives once in `sdlc-config.yml` under `folders` (repo-relative path without trailing slash, or `null` if absent). Use the role defaults in `docs/sdlc-contract.md` → *Documentation Folders* (`standalone`: `plans`, `docs/decisions`, `specs`, `wiki`; `project`: `plans`, `wiki/decisions`, `null`, `wiki`; `target` code/IaC: `null`, `null`, `specs`, `null`; `target` ops: all `null`). Ask for each folder in turn, one question at a time, with your recommendation:

- **Already on v2 (`sdlc-config.yml` has `folders`):** recommend current values and only analyse folders that changed or don't exist yet.
- **New repo (no existing doc folders):** recommend the role defaults above.
- **Migrating from v1 (Folders table in `repo-structure.md` using `pm_docs`):**
  - Inspect what sits inside the old `pm_docs` folder (`plans/`, `product/`, `fdr/`, `architecture/adr/`, `architecture/code/`).
  - Propose a concrete v2 migration plan and let the user pick per item:
    - Detach `plans/` out of `user_docs`/`wiki` into top-level `plans/` (`active/` + `archive/`, preserving any non-`.md` assets under `artifacts/`).
    - Consolidate separate `fdr/` and `adr/` folders into `folders.decisions` (`wiki/decisions` in `project`, `docs/decisions` in `standalone`; in `target` repos, flag existing in-repo ADRs to move into the owning `project` repo).
    - Flag any `architecture/code/` per-module `Current State` docs as legacy under v2 (offer to keep, archive, or remove — never delete without explicit confirmation).
    - Remove the redundant **Folders** table from `.sdlc/repo-structure.md` once migrated into `sdlc-config.yml`.
- **Existing non-adlc repo:** classify each existing folder by content rather than name (plans, decisions/ADRs/FDRs, specs/contracts, user docs or site-generator configs like `mkdocs.yml` / `docusaurus.config.*` / `conf.py` / `book.toml`, or mixed). Present a short table and for each non-default folder offer:
  - **Keep in place** (recommended when a site generator, CI, or published URLs pin the path).
  - **Move to the default** (`git mv` plus fixing every inbound link found via `git grep -n '<old>/'` in `README.md`, `AGENTS.md`/`CLAUDE.md`, CI, workflows, and docs).
  - **Split a mixed folder** (separating plans, decisions, specs, and user docs with the same link check).

Older decision folders kept in place: offer `folders.decisions_archive` (a block list of those folders, read-only, default none; valid with `decisions: null` too). New records still go only to `folders.decisions`.

Collect chosen actions; nothing moves until step 9.

### 3. Detect the ecosystem and propose quality gates & tooling
Inspect manifests at the root (and one level down for monorepos): `package.json`, `pyproject.toml`, `uv.lock`, `requirements*.txt`, `go.mod`, `Cargo.toml`, `pom.xml`, `build.gradle*`, `*.csproj`/`*.sln`, `Gemfile`, `composer.json`, plus IaC/ops/docs indicators (`Dockerfile`, `docker-compose*.yml`, `*.tf`, `ansible.cfg`, link-check scripts) and `.github/workflows/`.

Propose `quality_gates.test`, `lint`, `format_check`, `type_check`, and `security` (a deterministic SAST / dependency-audit / secret-scan command — only if CI already runs one) — preferring the exact commands CI runs. Omit any gate the repo doesn't have (or use `quality_gates: {}` for pure docs/ops/infra/project repos; that is valid, not missing scope). Confirm each gate, then confirm the fresh-worktree dependency-install command for `tooling.md` (or `none` if none needed).

#### CI provider
Ask `ci.provider`, recommending `github` when `.github/workflows/` already runs the gates, else asking:
- **`github`** (default): write `ci: {provider: github}` or omit the block.
- **`agent`** (the `ci` agent runs the gates in a local container and posts a commit status; see `docs/sdlc-contract.md` -> *Agent CI*). Say that it only runs on pushes the agents make (or `/ci <PR>`), and that it runs PR code on this machine inside a container. On a yes, run the **`ci-setup`** skill (`<this skill's directory>/../ci-setup/SKILL.md`) now: it checks the engine, image, `ci` block, bot, dry run and required check, does what needs no root, and hands the user the commands that do. Then continue here.

### 4. Workflow, identity & auto-merge defaults
Confirm, one at a time, with these defaults:
- `implement.worktree_path` (`.worktrees/issue-{issue}`), `implement.branch` (`issue-{issue}-{slug}`), `implement.max_changed_loc` (`500`).
- `prototype.worktree_path` (`.worktrees/prototype-{slug}`), `prototype.branch` (`prototype-{slug}`).
- `review.bots` (external automated PR reviewer logins; `[]` is fine).
- `identities` (optional per-role GitHub Apps for `analyst`, `pm`, `coder`, `tester`, `reviewer`, and `ci` when `ci.provider: agent`): follow [Bot identities](#bot-identities).
- `review.auto_merge` (optional; default `enabled: false`, `merge_method: squash`, `escalate_labels: ["security", "breaking-change", "needs-human-review"]`). Note that autonomous merge requires a separate `identities.reviewer` GitHub App (GitHub forbids self-approval) plus branch protection and `.github/CODEOWNERS`.
- `model_hints` (optional; map capability tiers `deep`/`balanced`/`fast` to this host tool's concrete models, only if the host can choose models; omit otherwise). Explain that attribution still records the exact model that ran.
- `self_improvement` (optional; default `mode: ask`, `plugin_repo: NunoMotaRicardo/nmr-adlc-v2`). Explain that agent suggestions become issues: local ones here, plugin ones in the plugin repo, which is **public**. Ask the mode: `ask` (default; you review each plugin draft before it is filed), `auto` (opt-in; filed after an automatic safety scan, no review) or `off` (suggestions shown in text only). Say that the safety scan is a pattern floor, not a guarantee, which is why `auto` is opt-in. Optional `identities.improver` (falls back to `pm`).
- `implement.require_plan_approval` (`medium` | `high` | `never`; default `never`) — Medium+ slices need the `plan-approved` label before `implement` starts.
- `review.documentation_standard` (`lean` default).
- Offer to add `.worktrees/` to `.gitignore`.

#### Bot identities
Run automatically when `~/.config/adlc-bots/` (or `$ADLC_BOTS_DIR`, called `<bots>` below) holds any `*.pem` or `<role>.json`, or the user wants bots. Otherwise omit `identities` and point to the wiki's "Setting Up Separate GitHub Apps". Apply steps 1–4 without asking per file (they only touch the helper, its link, permissions and missing configs) and report each change.

1. **Helper:** `<bots>/adlc-bot-token` must match `<this skill's directory>/../../scripts/adlc-bot-token`. Missing → copy it. Different → copy the old one to `adlc-bot-token.bak`, then replace; if the installed file has features the plugin copy lacks (newer or hand-edited), ask first instead.
2. **Link:** `~/.local/bin/adlc-bot-token` → `<bots>/adlc-bot-token` (`ln -sfn`), never into the plugin's versioned cache. A regular file at that path → ask. Check `command -v adlc-bot-token`; if not found, tell the user to add `~/.local/bin` to `PATH`.
3. **Permissions:** `chmod 700 <bots>`, `chmod 600 <bots>/*.pem <bots>/*.json`, `chmod 755 <bots>/adlc-bot-token`.
4. **Role configs:** for each role without `<role>.json`, find its key: `<role>.pem`, or a downloaded `<app-slug>.<date>.private-key.pem` whose slug names the role (several matches → ask). Get the App ID with `gh api /apps/<app-slug> --jq .id` (404 → ask the user for it). Write `{"app_id": "...", "private_key": "<absolute path>"}` with mode `0600`; keep the key's filename. No key → report the role as unconfigured. Never rewrite an existing `<role>.json` without asking.
5. **Verify:** for each configured role run `adlc-bot-token <role> --refresh >/dev/null` and `GH_TOKEN="$(adlc-bot-token <role>)" gh api --paginate /installation/repositories --jq '.repositories[].full_name'` (on `multiple installations`, set `installation_id` from `--list-installations`). Report a role × repo table and flag installations covering repos outside this system. Probe read permissions with each role's token (403 = missing; on public repos a 200 proves nothing, so confirm on the App installation page instead; write permissions cannot be probed without writing, and permission edits take effect only after being accepted on the installation page):
   - `ci` (or `tester` standing in under `ci.provider: agent`): `gh api "repos/<slug>/commits/<default_branch>/statuses?per_page=1"` (confirm `Commit statuses: R/W` and `Pull requests: R/W`).
   - `pm`: `gh api "repos/<slug>/commits/<default_branch>/statuses?per_page=1"` (Commit statuses: Read) and `gh api "repos/<slug>/commits/<default_branch>/check-runs?per_page=1"` (Checks: Read); 403 = missing.
   - `coder`, `tester`, `reviewer`: `gh api "repos/<slug>/actions/runs?per_page=1"` (Actions, also covers reviewer job logs) and `gh api "repos/<slug>/commits/<default_branch>/check-runs?per_page=1"` (Checks); plus `reviewer` and `pm` `gh api "repos/<slug>/commits/<default_branch>/statuses?per_page=1"` (Commit statuses: Read), and `tester` `gh api "repos/<slug>/issues/<n>"` (Issues: Read).
   - Ask whether `reviewer` should get optional `Actions: R/W` (re-runs unrelated failed jobs once; without it, returns `CI_RERUN_NEEDED`); have the owner confirm `Workflows` (`coder`) and the rest of the wiki's App permissions table on the installation page.
6. **`identities` block:** for each passing role write `git_name: "<app-slug>[bot]"`, `git_email: "<user-id>+<app-slug>[bot]@users.noreply.github.com"` (`<user-id>` = `gh api "users/<app-slug>%5Bbot%5D" --jq .id`, not the App ID), and `token_cmd: "adlc-bot-token <role>"`; offer to copy across this repo and managed/project repos. Never store secrets. **Security & wrappers:** `token_cmd` executes as a command (default-branch only and allowlisted to `^adlc-bot-token [a-z0-9][a-z0-9_-]*$` per `docs/sdlc-contract.md` -> *Reading config from the default branch* — never copy `identities` from an untrusted branch/PR/issue). If the user has a generic `gh` wrapper (e.g. `ngh`), tell them to add "role bots win over the generic wrapper wherever `identities` exist" to user-level instructions (`docs/sdlc-contract.md` -> *Bot Auth & Attribution*).

### 5. GitHub Project board (optional)
Ask whether the user wants a GitHub Project v2 board. If not, omit `github.project`.
- If `role: target` and `project_repo.path` exists with `github.project` already configured in its `.sdlc/sdlc-config.yml`, offer to copy that shared `github.project` block directly.
- Otherwise ask for the board number (or run `gh project list --owner <owner>`), then `gh project list --owner <owner> --format json` for the node ID and `gh project field-list <number> --owner <owner> --format json` for the `Status` field ID and option IDs; map option names to `backlog`, `ready`, `in_progress`, `in_review`, optional `waiting` (non-blocking, time-bounded ops criteria), optional `sign_off` (non-blocking PM approval), and `done`, and confirm. If no option maps to `waiting` or `sign_off` (a copied block included), offer to [add it](#add-a-missing-waiting-or-sign_off-status).
- On `missing required scopes`, tell the user to run `gh auth refresh -s read:project -s write:project` themselves and retry after they confirm.

#### Add a missing `waiting` or `sign_off` status
Ask first, naming the board (it may be shared by several repos) and the option(s) to add (`Waiting`, `Sign-Off`); change nothing without a yes. On a no, leave the key(s) unset: `pm` relies on the `status:waiting` / `status:sign-off` label.

Run these with the user's own `gh` session. `<tmp>` is the literal path `mktemp -d` prints (shell variables do not survive between calls).

1. Save every item's status (all pages, archived items included; an item without a status is saved as `none`):
   ```bash
   gh api graphql --paginate -f project=<project-id> -f query='
     query($project: ID!, $endCursor: String) { node(id: $project) { ... on ProjectV2 {
       items(first: 100, after: $endCursor, archivedStates: [ARCHIVED, NOT_ARCHIVED]) {
         pageInfo { hasNextPage endCursor }
         nodes { id fieldValueByName(name: "Status") { ... on ProjectV2ItemFieldSingleSelectValue { optionId } } }
   } } } }' --jq '.data.node.items.nodes[] | [.id, (.fieldValueByName.optionId // "none")] | @tsv' > "<tmp>/items.raw" && LC_ALL=C sort "<tmp>/items.raw" > "<tmp>/items-before.tsv"
   ```
2. Read the existing options:
   ```bash
   gh api graphql -f field=<status-field-id> -f query='
     query($field: ID!) { node(id: $field) { ... on ProjectV2SingleSelectField { options { id name color description } } } }' \
     --jq '.data.node.options[] | [.id, .name, .color, .description] | @tsv' > "<tmp>/options.raw" && LC_ALL=C sort "<tmp>/options.raw" > "<tmp>/options-before.tsv"
   gh api graphql -f field=<status-field-id> -f query='
     query($field: ID!) { node(id: $field) { ... on ProjectV2SingleSelectField { options { id name color description } } } }' \
     --jq '.data.node.options' > "<tmp>/options.json"
   ```
   A failed read in step 1 or 2: stop before changing anything.
3. Write `<tmp>/update.json`. `options` is **every** entry of `options.json`, each with its `id`, `name`, `color` and `description` unchanged, plus the new one(s) without an `id`, placed in board order (In Review, Waiting, Sign-Off, Done). An existing option sent without its `id` is recreated and its items lose their status.
   ```json
   {"query": "mutation($field: ID!, $options: [ProjectV2SingleSelectFieldOptionInput!]!) { updateProjectV2Field(input: {fieldId: $field, singleSelectOptions: $options}) { projectV2Field { ... on ProjectV2SingleSelectField { options { id name } } } } }",
    "variables": {"field": "<status-field-id>", "options": [
      {"id": "<existing-id>", "name": "<name>", "color": "<COLOR>", "description": "<description>"},
      {"name": "Waiting", "color": "BLUE", "description": "Merged; time-bounded checks pending"},
      {"name": "Sign-Off", "color": "GREEN", "description": "Verified; awaiting human close"}
   ]}}
   ```
4. Check that every id in `options.json` is in `update.json`, then send it once: `gh api graphql --input "<tmp>/update.json"`.
5. Re-read, whether or not the call succeeded: repeat the first command of steps 1 and 2 into `items-after.tsv` and `options-after.tsv` (sorted the same way), then:
   ```bash
   LC_ALL=C comm -23 "<tmp>/options-before.tsv" "<tmp>/options-after.tsv"   # expected: no output
   LC_ALL=C comm -23 "<tmp>/items-before.tsv" "<tmp>/items-after.tsv"       # expected: no output
   ```
   Items and options added since the save do not show.
6. **Any output, or a re-read that fails:** report each line (saved option, or item ID and saved option ID) and the path of `<tmp>`, keep that folder, leave the new key(s) unset, and do not guess or repair; the user decides. **Failed call, nothing differs:** report the error and leave the key(s) unset (label only). **Success, nothing differs:** write the new option ID(s) from the response into `statuses.waiting` / `statuses.sign_off`.

### 6. Companion `.sdlc/` prose docs
Fill from `templates/sdlc/` using what you detected:
- **`repo-structure.md`** — layers, dependency rule, where code/tests/data live, entry points (no Folders table — it lives in `sdlc-config.yml`). Keep brief or optional for pure `role: project` repos.
- **`quality-gates.md`** — CI workflow reference (or agent CI: image and `status_context`), SAST location, merge policy.
- **`tooling.md`** — fresh-worktree setup command, run/query commands, required tools, env var names (never values).

- **`audit.yml`** (optional): do not create it here. Say that `/audit` proposes a metric list on its first run (template `templates/sdlc/audit.yml`), with reports under `audit.report_dir` (default `docs/audits`).
- **Audit report folder:** the storage repo is the `project` repo when there is one, else this repo. Compare `audit.report_dir` in its config with its `.sdlc/repo-structure.md`; on a conflict, ask whether to change the rule or the folder. Offer a CODEOWNERS entry for the folder there, because `baseline.json` carries command approvals. When the storage repo is not the repo being set up, report what to change there and do not edit it.

Mark anything you could not determine as `<TODO: ...>` rather than guessing.

#### Areas (optional, monorepo-style repos)
If step 3 revealed 2+ independently-owned slices (e.g. `backend/`, `frontend/`, `db/` or `migrations/`, separate packages with their own build), propose areas:
- Infer each area's scope, entry points (3–6 files), build/validate command, standards, one short canonical pattern, forbidden zones (paths owned by other areas) and handoff notes from the code and CI. Fill `templates/sdlc/area.md` into `.sdlc/areas/<area>.md` (one file each, ≤~80 lines).
- Propose `areas.sequence` (waves; e.g. schema → service → API → UI, independent areas in the same wave) and optional `areas.routing_hints`.
- For `project` + `target` setups, area files live in the **target** repo; the `project` repo's `repos.yml` only points to them (`notes`). Single-area repos skip this; `repo-structure.md` remains the fallback.
- Reference a filled example: `<this skill's directory>/../../examples/multi-area/`.

### 7. GitHub Issue Forms, PR template & `CODEOWNERS` (`.github/`)
Ask whether to install the canonical templates from `<this skill's directory>/../../templates/github/` per `docs/sdlc-contract.md` → *Template Assignment by Role*, honouring the no-overwrite rule:
- **`role: project`:** copy `ISSUE_TEMPLATE/project/*` into `.github/ISSUE_TEMPLATE/` and populate `config.yml`'s `contact_links` with one entry per `role: target` repo from `.sdlc/repos.yml`.
- **`role: target`:** choose forms by `kind` (from `project`'s `repos.yml`, else ask): `code` → `work-item.yml`, `bug.yml`, `research.yml`, `parent.yml`, `config.yml` (`operational.yml` optional); `operations | infra` → `operational.yml` (primary), `work-item.yml`, `research.yml`, `parent.yml`, `config.yml` (skip `bug.yml` unless runnable tests exist); `docs` → `work-item.yml`, `research.yml`, `config.yml`. Copy `pull_request_template.md` and **trim it**: drop `specs/` or `user_docs` when `null`, keep one Quality Gates row per configured `quality_gates.*` (for `quality_gates: {}`, replace the table with a one-line note on what stands in for gates). Copy `CODEOWNERS` (substituting `@<owner>` and confirming sensitive paths). For non-code `work-item.yml`, note that `Size` LOC approximates changed lines and `Spec & Decision Refs` may be `none` when `folders.specs` is `null`.
- **`role: standalone`:** copy `ISSUE_TEMPLATE/target/*` (`operational.yml` optional) plus `request-*.yml`, `plan.yml`, and optional `idea.yml` from `project/`, plus trimmed `pull_request_template.md` and `CODEOWNERS`.

#### Type labels & board view
Create the role's type labels idempotently with `gh label create <name> --repo <slug> --color <hex> --description "<text>" --force` (updates existing, never deletes) per `docs/sdlc-contract.md` → *Type Labels & Board View*: `project`/`standalone` Request + `plan` (+ `idea`/`research` if installed), `target`/`standalone` `task` (+ `operational` for ops/infra), `accepted` on **all roles** (tell the user only a maintainer applies it), and `plugin-feedback`, `gap`, `bug`, `improvement` when `plugin-feedback.yml` is installed. If `github.project` is configured, print the contract's single-view recommendation (Board layout, slice by Labels, group by Parent issue, optional `-status:Done`; views cannot be created via API).

### 8. Sync `user_docs` to the GitHub Wiki & scaffold folders (optional)
Skip wiki sync if `folders.user_docs` is `null`. Otherwise ask whether to mirror `folders.user_docs` to the GitHub Wiki (if an existing wiki-sync workflow is found, propose updating it rather than adding a second one):
- **Yes:** copy `templates/sdlc/wiki-sync.yml` to `.github/workflows/wiki-sync.yml`, set branch to `default_branch`, update `paths` and `rsync` source if `folders.user_docs` isn't `wiki`, set `wiki_sync.enabled: true` and confirm `wiki_sync.auto_sidebar` (default `true`). Tell the user the one-time step: enable Wikis in repo settings and create one initial wiki page by hand.
- **No:** set `wiki_sync.enabled: false`.

Scaffold any chosen non-`null` folders that do not exist yet:
- `folders.plans`: create `<plans>/active/.gitkeep` and `<plans>/archive/.gitkeep`.
- `folders.decisions`: create `<decisions>/README.md` noting the unified `YYYY-MM-DD-<slug>.md` format.
- `folders.user_docs`: create `<user_docs>/Home.md` (plus `_Sidebar.md` only if `wiki_sync.enabled: true` and `auto_sidebar: false`).
- Do **not** pre-create `folders.specs`; the first code PR creates it alongside the first domain spec.

### 9. Write, migrate, and report
Write `.sdlc/sdlc-config.yml`, `repo-structure.md`, `quality-gates.md`, `tooling.md`, plus `repos.yml`, `.github/` templates/workflow, new folder scaffolds, and `.gitignore` edit only if chosen — honouring the no-overwrite rule on every file.

If the step 1 visibility rule was accepted, append it, in the words step 1 gives, to `AGENTS.md` (else `CLAUDE.md`; neither exists → create `AGENTS.md`) in each repo checked out here (the project repo and each public target). An existing file is only appended to, after a yes for that file. When one of the two is a symlink to the other, write the real file once; a file that already holds the rule is left as is.

Then apply any folder migrations chosen in step 2 (`git mv` and fixing every broken link/path listed in the proposal). Re-run `git grep -n '<old>/'` afterwards and report any remaining reference.

Finish by listing every file created, moved, modified, or skipped, all open `<TODO>` items, and reminding the user that nothing was committed — they review and commit.

**Friction check:** before finishing, if any plugin instruction was ambiguous, contradictory or forced an improvised step, record it per `../improve/capture.md`; otherwise add nothing.
