# Installation & Setup

This guide covers installing **adlc**, configuring repositories with `setup`, and setting up the optional **5 GitHub Apps + GitHub branch protection / `CODEOWNERS`** required for autonomous PR approval and merging.

---

## Prerequisites

1. **`git`** (with worktree support)
2. **[GitHub CLI (`gh`)](https://cli.github.com/)**, authenticated (`gh auth status`)
3. **`jq`** (used by `reviewer` to assemble GitHub PR review JSON payloads)
4. **Optional — Project board scopes:**
   ```bash
   gh auth refresh -s read:project -s write:project
   ```

---

## Installing the Plugin

- **Claude Code:**
  ```bash
  claude plugin marketplace add NunoMotaRicardo/nmr-plugins
  claude plugin install adlc-v2@nmr-plugins
  ```
- **Antigravity:**
  ```bash
  agy plugin install https://github.com/NunoMotaRicardo/nmr-adlc-v2
  ```
- **Gemini CLI:**
  ```bash
  gemini extensions install https://github.com/NunoMotaRicardo/nmr-adlc-v2
  ```
- **Codex, Copilot CLI, and Cursor:** Add the [nmr-plugins](https://github.com/NunoMotaRicardo/nmr-plugins) marketplace and install `adlc-v2`.

---

## Configuring a Repository with `setup`

Run `/setup` inside each repository. `setup` works interactively (one question at a time with recommended answers, never overwrites without asking, never commits or pushes):

1. **Repo detection & `role`:** Confirms `default_branch`, GitHub `owner`/`repository`/`slug`, and repo role (`project`, `target`, or `standalone`), wiring `.sdlc/repos.yml` (in `project`) or `project_repo` (in `target`). If a private or internal `project` repo feeds a public `target`, `setup` warns that sub-issues, PRs and commits there are public and offers to record the rule in both repos' agent instructions.
2. **Documentation folders (`folders` in `sdlc-config.yml`):** Configures `plans`, `decisions`, `specs`, and `user_docs` — and offers clean v1→v2 migration (detaching `plans/` into `active/` + `archive/`, consolidating `fdr/`+`adr/` into `decisions/`, removing the old `repo-structure.md` Folders table).
3. **Ecosystem, quality gates & tooling:** Proposes `quality_gates.*` (including an optional `security` scanner command) matching CI verbatim plus fresh-worktree setup in `tooling.md`; `quality_gates: {}` is valid for docs/ops/infra repos. Issue forms and the PR template are installed per target `kind` (code vs. operations/infra/docs) and trimmed to the repo's folders and gates.
4. **Workflow, bot identities & auto-merge:** Confirms worktree/branch templates, `max_changed_loc`, `review.bots`, optional `identities.{analyst,pm,coder,tester,reviewer}`, and optional `review.auto_merge`.
5. **GitHub Project v2 board (optional):** Maps `Status` options to `backlog`, `ready`, `in_progress`, `in_review`, optional `waiting`, optional **`sign_off`**, and `done` (in `target` repos, offers to copy the shared block from `project_repo`). If `waiting` or `sign_off` is missing, `setup` offers to add it through the API: on your yes it saves every item's status, adds the option(s) keeping existing option IDs, then checks that nothing changed. If you decline or the call fails, `pm` uses the `status:waiting` / `status:sign-off` label.
6. **Companion `.sdlc/` docs:** Writes `repo-structure.md`, `quality-gates.md`, and `tooling.md`.
7. **GitHub Templates & `CODEOWNERS` (`.github/`):** Installs role-specific YAML Issue Forms (`request-feature.yml`, `request-improvement.yml`, `request-security.yml`, `request-platform.yml`, `request-operational.yml`, `bug.yml`, `plan.yml`, `idea.yml`, `research.yml` + `contact_links` for `project`; `work-item.yml`, `bug.yml`, `research.yml`, optional `operational.yml`, `parent.yml`, `pull_request_template.md`, and `CODEOWNERS` for `target`/`standalone`).
8. **Self-improvement mode:** Asks for `self_improvement.mode` (`ask` default, `auto` opt-in, `off`) and states that plugin issues are filed in a **public** repo and that the safety scan is a floor, not a guarantee. See [Plugin Feedback Loop](Skills-Reference#plugin-feedback-loop).
9. **Wiki sync & scaffolding:** Optionally installs `.github/workflows/wiki-sync.yml` (`auto_sidebar: true`) and scaffolds missing folders.

---

## Setting Up Separate GitHub Apps & Autonomous Merge

Separate GitHub Apps are **technically required** for autonomous PR merging because **GitHub forbids a PR author from approving their own PR**. They also give every role its own avatar, audit trail, and least-privilege permissions.

### Step 1 — Create the 5 GitHub Apps
In GitHub: **Settings → Developer settings → GitHub Apps → New GitHub App** (create one per role; uncheck **Webhook → Active** unless you run a webhook server; upload distinct icons; generate a `.pem` private key per app and store locally outside git):

| App (example name) | Repository Permissions | Install On |
|---|---|---|
| `<prefix>-analyst[bot]` | `Issues: R/W`, `Contents: R/W` (project) / `Read` (target) | `project` (+ read-only on `target`) |
| `<prefix>-pm[bot]` | `Issues: R/W`, `Pull requests: Read`, `Contents: Read`, `Commit statuses: Read`, `Checks: Read` *(read-only; lets the acceptance audit verify per-PR CI)* | `project` + all `target` repos |
| `<prefix>-coder[bot]` | `Contents: R/W`, `Pull requests: R/W`, `Issues: R/W`, `Workflows: R/W` *(to push `.github/workflows/` changes)*, `Actions: Read`, `Checks: Read` *(to read CI results)* | `target` repos (and `project` if needed) |
| `<prefix>-tester[bot]` | `Contents: R/W`, `Pull requests: R/W`, `Issues: Read` *(to read the issue's Acceptance Criteria)*, `Actions: Read`, `Checks: Read` *(to read CI results)* | `target` repos |
| `<prefix>-ci[bot]` *(only for `ci.provider: agent`; recommended over the tester fallback, see [Agent CI Setup](Agent-CI#4-the-ci-bot-recommended))* | `Commit statuses: R/W`, `Pull requests: R/W` *(head SHA, results comment)*, nothing else | repos using agent CI |
| `<prefix>-reviewer[bot]` | `Pull requests: R/W`, `Contents: R/W` *(for merge API)*, `Checks: Read`, `Actions: Read` *(to read CI job logs; optionally `Actions: R/W` so it can re-run, once, a failed job unrelated to the diff, such as a flaky test; without it, it asks you to re-run the job)*, `Commit statuses: Read` *(read-only)* | `target` repos (and `project`) |

After changing an App's permissions, the owner must also accept the updated permissions on each App installation (GitHub: **Settings → Applications → Installed GitHub Apps → Review request**); until then the installation token keeps the old permissions.

Wire a local token helper (e.g., `adlc-bot-token <role>` printing a short-lived installation token to stdout) into `identities.<role>.token_cmd` in `.sdlc/sdlc-config.yml`. *(Note: commits pushed with GitHub App tokens trigger GitHub Actions CI normally, unlike `GITHUB_TOKEN`.)*

### Step 1b — Install & Configure the Included `adlc-bot-token` Helper
**adlc** ships a dependency-free reference helper at [`scripts/adlc-bot-token`](https://github.com/NunoMotaRicardo/nmr-adlc-v2/blob/main/scripts/adlc-bot-token) (Python 3 stdlib + `openssl`, no pip packages required):

**Automatic:** save each App's `.pem` in `~/.config/adlc-bots/` and run `/setup bots`. It does the steps below, verifies every role and writes `identities`. Run it again after a plugin update to refresh the helper. Manual equivalent:

1. Copy it to the config folder and link it onto your `PATH`:
   ```bash
   install -Dm755 /path/to/nmr-adlc-v2/scripts/adlc-bot-token ~/.config/adlc-bots/adlc-bot-token
   ```
   ```bash
   ln -sfn ~/.config/adlc-bots/adlc-bot-token ~/.local/bin/adlc-bot-token
   ```
2. Initialize each role config (`0600` permissions in `~/.config/adlc-bots/`):
   ```bash
   for role in analyst pm coder tester reviewer; do
     adlc-bot-token --init "$role"
   done
   ```
3. Save each App's downloaded `.pem` key to `~/.config/adlc-bots/<role>.pem` (`chmod 600 ~/.config/adlc-bots/*.pem`) and fill in `app_id` in `~/.config/adlc-bots/<role>.json`.
4. If an App has a single installation, `installation_id` is auto-discovered; otherwise list and copy it with:
   ```bash
   adlc-bot-token reviewer --list-installations
   ```
5. Verify token minting & caching (tokens cache in `~/.cache/adlc-bots/` with `0600` permissions and auto-refresh 5 minutes before expiry):
   ```bash
   adlc-bot-token reviewer --refresh >/dev/null && echo ok
   ```

### Using Both Claude Code and Antigravity (`agy`) — Share the Same 5 Bots
Do **not** create separate GitHub Apps per AI tool (10 apps). Create **one set of 5 role-based GitHub Apps** (`analyst`, `pm`, `coder`, `tester`, `reviewer`) and share them across both Claude Code and Antigravity (as well as Codex, Cursor, or Gemini CLI):

- **Why shared role apps win:** GitHub permissions and PR self-approval rules are **per role**, not per tool. Sharing 5 role apps keeps `.sdlc/sdlc-config.yml` identical regardless of which tool opens the repo, halves `.pem` key management, and lets you mix tools/models freely (for example, coding in Claude Code as `<prefix>-coder[bot]` and reviewing in Antigravity as `<prefix>-reviewer[bot]`).
- **Keeping tool & model visibility:** Even when both tools act through the same role bot, every operation carries standardized attribution:
  - **Git commits** end with `Tool: <Tool>` and `Model: <Model>` trailers (preserved in git history and squash-merge commit bodies).
  - **Every GitHub Issue, PR body, PR Review, Report, and Comment/Reply** ends with:
    `<sub>` `` `role: <role>` · `tool: <tool>` · `model: <model>` `` `</sub>`
- **Precedence over generic tool-level bot rules:** If you have a global tool rule (such as a default Antigravity bot identity for general repos), configure it so **a repo's `.sdlc/sdlc-config.yml` `identities.<role>` takes precedence** inside ADLC-managed repos, while non-ADLC repos keep using your generic tool bot.
- **Local setup for both tools:**
  1. Install the helper once (Step 1b) and verify `~/.local/bin` is in `PATH` for both Claude Code and Antigravity shells.
  2. Keep the 5 `<role>.json` + `<role>.pem` files once in `~/.config/adlc-bots/` (`chmod 700` dir, `chmod 600` files); both tools share the `~/.cache/adlc-bots/` token cache automatically.
  3. **Claude Code:** ensure your `~/.claude/settings.json` allows executing `adlc-bot-token` (or prompts once to allow `adlc-bot-token *`).
  4. **Antigravity (`agy`):** standard sandboxed commands cannot reach `~/.config/adlc-bots/` or GitHub's network, so `adlc-bot-token`, `git push`, and `gh` calls run with network/host approval (prefix-allowing `adlc-bot-token` keeps approvals smooth).

### Step 2 — Configure Repository Settings (on every `target` / `standalone` repo)

1. **Settings → General → Pull Requests:**
   - Enable **Allow squash merging**.
   - Enable **Automatically delete head branches**.
   - Enable **Allow auto-merge** (lets `reviewer` enable native auto-merge right when it submits `APPROVE`).
2. **Settings → Rules → Rulesets** (protecting `default_branch`, e.g., `main`):
   - **Require a pull request before merging** → **ON**
   - **Required approvals:** **`1`** *(satisfied by `reviewer[bot]` approving `coder[bot]`'s PR)*
   - **Dismiss stale pull request approvals when new commits are pushed** → **ON** *(critical: revokes approval if `coder` pushes anything after `APPROVE`)*
   - **Require conversation resolution before merging** → **ON** *(guarantees every review/Copilot thread is resolved)*
   - **Require status checks to pass** → **ON** *(select your CI gate jobs so red CI can never merge)*
   - **Require review from Code Owners** → **ON** *(enforces human approval via `.github/CODEOWNERS` on sensitive paths like `.github/`, `.sdlc/`, `CLAUDE.md`, `auth/`, `deploy/`)*
   - **Block force pushes** & **Restrict deletions** → **ON**

> **Agent CI instead of GitHub Actions?** Follow [Agent CI Setup](Agent-CI) (container engine, CI image, `ci` App, required `adlc/ci` check).

### Step 3 — GitHub Project v2 & Wiki One-Time Steps
- **Project v2 (Personal vs. Org note):** GitHub grants GitHub Apps `Projects: R/W` only on **Organization-owned** Projects v2. On a personal-account Project v2, `pm` uses its bot identity for issues/sub-issues/comments and falls back to your authenticated user `gh` session (`gh auth refresh -s read:project -s write:project`) solely for `gh project item-add` / `item-edit`. Add a **`Sign-Off`** option to your board's `Status` field and map its ID to `github.project.statuses.sign_off`.
- **GitHub Wiki mirroring:** Enable **Wikis** under **Settings → General → Features** and create one initial page manually so `<repo>.wiki.git` exists before `wiki-sync.yml` runs.
