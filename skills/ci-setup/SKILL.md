---
name: ci-setup
description: >
  Prepare this machine and repo for agent CI (`ci.provider: agent`): checks every requirement
  (container engine, rootless mode, user mapping, CI image, `ci` config, bot permissions,
  required status check, dry run), does each missing step that needs no root after asking,
  and tells the user the exact command for anything that needs sudo or GitHub admin. Use for
  "/ci-setup", when `setup` chooses the agent CI provider, on a new machine, or when the `ci`
  agent reports the engine unavailable.
---

# CI Setup

You run in the **main thread**, interactively. You bring one machine and one repo to a working agent CI (`docs/sdlc-contract.md` -> *Agent CI*), and you are safe to re-run: every step checks first and skips what is already done. User guide: the plugin wiki page **Agent CI Setup** (`<this skill's directory>/../../wiki/Agent-CI.md`).

The engine helper is `<this skill's directory>/../../scripts/adlc-ci-engine` (called `<engine-helper>` below; run it by that path, it is never copied into the repo). It is per machine, not per repo, which is why it lives in the plugin and not in `.sdlc/`: a script in `.sdlc/` could be changed by any PR and then run with sudo.

## Rules
- **Never run sudo, `<engine-helper> install`, or anything that needs a password.** Give the user the exact command to run in their own terminal, wait for them to say it's done, and re-check.
- **Ask before each change** (pulling or building an image, editing files, GitHub settings), with your recommendation first. Accept "yes" as taking it.
- **Never commit or push.** File changes stay in the working tree for the normal PR path.
- Never add the user to the `docker` group or suggest it. Never read tokens from files.
- Bot calls follow `docs/sdlc-contract.md` -> *Bot Auth & Attribution* (plain `gh`, never `ngh`).

## Checklist
Run the checks in order. Keep a table of `item | status (done / done now / user action / skipped) | detail` and show it at the end.

### 1. Repo configured
`.sdlc/sdlc-config.yml` missing → stop and tell the user to run `setup` first. Note whether the working-tree `ci` block says `provider: agent`, and separately whether the default branch's copy does (`<this skill's directory>/../../scripts/read-default-config.sh config`). The `ci` agent only trusts the default branch.

### 2. Container engine (machine)
Run `<engine-helper> check <engine>` (`ci.engine`, else `podman`; `docker` only when configured or the user asks for it) and read its `OK` / `MISSING` / `INFO` lines.
- Not Linux → point to the wiki page's engine table (Podman Desktop, Docker Desktop, OrbStack, Colima), wait, then re-check `<engine> info` directly.
- `MISSING engine_installed` or `MISSING subids` with Podman → user action: *run `<engine-helper> install` in your terminal* (it installs rootless Podman and the subordinate ID ranges with sudo, printing each command and asking first). Wait, then re-run `check`.
- The user prefers Docker and it's missing → user action: install Docker following docs.docker.com (rootless mode recommended). Wait, re-check.
- `MISSING engine_reachable` → show the line's hint. `podman system migrate` needs no root: offer to run it. Starting a rootful daemon needs sudo, so that is a user action.
- `INFO warning` (rootful Docker) → say once that rootless Podman is safer and offer to switch (`<engine-helper> install`, then `ci.engine: podman`). Accept their choice.
- Your own shell can't reach the engine although the user's terminal can (sandbox or permission prompt) → user action: allow the engine command or socket for this tool (wiki page, section 1).

### 3. Runtime proof (machine)
Run `<engine-helper> verify <engine>`. It runs one throwaway container with agent CI's exact flags. All of `container_run`, `file_ownership` and `network_none` must be `OK`. On `MISSING`, show the line and stop the machine part; don't guess flags. Steps run with `--init`: Podman needs `catatonit` for it (most distro packages pull it in), so if the line names it, installing it with the package manager is a user action.

### 4. CI image (repo)
- `ci.image` set → check it exists locally (`<engine> image inspect <image>`); offer to pull it if not.
- Not set → propose one from the repo's stack (manifests and version files such as `.nvmrc`, `.python-version`, `go.mod`): a full, non-`slim` official image, or a `ci/Dockerfile` when the gates need extra tools. On a yes:
  - **Official image:** `<engine> pull <image>`, then pin it (always use the fully qualified name, e.g. `docker.io/library/node:22-bookworm`: Podman may not resolve short names): `<engine> image inspect --format '{{index .RepoDigests 0}}' <image>`.
  - **Dockerfile:** write `ci/Dockerfile` (base image plus the missing tools; installs happen at build time, as root, inside the build), build `<engine> build -t local/<repo>-ci:1 ci/`, and add the rebuild command to `.sdlc/tooling.md`.
- Probe the image for every tool the gates and `ci.setup` call, with no network (one tool per iteration in a POSIX loop — `command -v` with multiple names may report only the first under `sh`): `<engine> run --rm --network none --entrypoint sh <image> -c 'rc=0; for t in git <tool> ...; do command -v "$t" >/dev/null || { echo "missing: $t" >&2; rc=1; }; done; exit $rc'`. Anything missing → back to the Dockerfile option.
- **Caches (offer on a yes/no):** each step is a new container and no extra host mounts are allowed, so only the image can keep dependencies and build output between runs. For a repo with lockfiles, offer to bake them into `ci/Dockerfile`, following *Caching in the CI image* below, and record the rebuild command in `.sdlc/tooling.md`.

#### Caching in the CI image
- **Lockfiles only:** build from a temporary context holding just the manifests and lockfiles, then fetch and compile dependencies there. No source in the image, so test results are never cached.
- **Bake outside `/work`, hand over inside it:** the checkout is mounted at `/work` and hides whatever the image holds there, `HOME` (`/work/.ci-home`) included, so baked caches go in image directories elsewhere. Each step is a new container, so only what `setup` writes under `/work` reaches the gate steps.
- **Download caches (`uv`, npm):** point the tool's cache variable at the image directory with `ENV`, and have `setup` install into the checkout (`.venv`, `node_modules`). A newly added package is downloaded again in `setup`: the installed result stays, the download is lost.
- **Go modules:** builds read the module cache itself, so keep it under `HOME`: set `ENV GOMODCACHE=/work/.ci-home/go/pkg/mod` (official `golang` images default it to `/go/pkg/mod`, inside the image), override `GOMODCACHE` with an image directory for the priming download only, and serve the baked modules as a proxy: `GOPROXY=file://<baked module dir>/cache/download,https://proxy.golang.org`.
- **Gates that need a cache offline** (for example a package build with an isolated build backend) can turn into silent skips: compare passed and skipped counts before and after.
- **Go build cache:** set `GOCACHE` to an image directory, and run the priming build with `/work` as the working directory, the path CI builds at (cache keys include paths).
- **Ownership:** give cache directories to the CI user's uid (a build argument). Go refreshes entry times only as owner, and trims entries not refreshed for 5 days.
- **uv:** set `UV_LINK_MODE=copy` (cache and checkout are on different filesystems).
- **New image tag** whenever the image definition changes, built on every CI host before the merge: the image name is read from the default branch.
- **Verify** with a throwaway dependency added after the image build: `setup` with network, then the gates offline.

### 5. `ci` block (repo)
Fill in or repair the working-tree `ci` block, one question at a time with defaults: `provider: agent`, `engine` (from step 2), `image` (step 4), `setup` (from `.sdlc/tooling.md`, adjusted so installs land in the checkout or `HOME`), `steps` (omit = all `quality_gates`; offer extra `run:` steps the current CI runs), `network: setup-only`, `timeout_minutes: 30`, `status_context: adlc/ci`. Show the diff before writing, and keep the template's comments. Also update `.sdlc/quality-gates.md` (image and status context).

### 6. Dry run (machine + repo)
Spawn the `ci` agent (`<this skill's directory>/../../agents/ci.md`) on the current branch as a **local-ref run with `config: working-tree`**, passing repo root and `plugin_root` (`<this skill's directory>/../..`). It reads the working-tree `ci` block, runs every step, and posts nothing. Fix failures by adjusting `setup`, `steps` or the image, then re-run. Never edit application code here.

### 7. Bot identity (GitHub)
- Resolve the CI identity: `identities.ci`, else `identities.tester`, else the default `gh` user.
- Bot configured → probe with its token: `GH_TOKEN="$(<printed command>)" gh api "repos/<slug>/commits/<default_branch>/statuses?per_page=1"` (403 = missing `Commit statuses`), where the command comes from `read-default-config.sh token-cmd <ci|tester>`. Writing can't be probed without writing, so ask the user to confirm `Commit statuses: Read & write` and `Pull requests: Read & write` on the App's installation page.
- No `ci` bot → recommend creating one (the tester fallback lets a code-pushing App satisfy the required check). User action: create the App with only `Commit statuses: Read & write` and `Pull requests: Read & write`, webhook off, installed on this repo only (wiki page, section 4), and save its key as `~/.config/adlc-bots/ci.pem`; then run `setup`'s **Bot identities** steps for the `ci` role.
- `pm` configured → probe the same statuses endpoint with `read-default-config.sh token-cmd pm` (403 = missing `Commit statuses: Read`; also probe `repos/<slug>/commits/<default_branch>/check-runs?per_page=1` for `Checks: Read`) so the acceptance audit can read per-PR CI.
- Least privilege: ask the user to confirm on each other role App's settings page that none has `Commit statuses: write` (`reviewer` and `pm`: Read only). The `ci` App keeps only `Commit statuses: R/W` and `Pull requests: R/W`: no `Contents` write and no commit comments.

### 8. Land the config (GitHub)
The `ci` agent reads the default branch only. If step 1 found the default branch without `provider: agent`, tell the user to merge these working-tree changes through a normal PR. That PR's own CI still runs under the old provider.

### 9. Required status check (GitHub, after landing)
Once `adlc/ci` has been posted at least once (`/ci <PR>` on any open PR), offer to require it on `<default_branch>`. Only on a yes, with the user's own `gh` login (admin), never a role bot: add `status_context` to the branch ruleset's required status checks with the `ci` App as its source (`integration_id` = `gh api /apps/<ci-app-slug> --jq .id`; no `ci` App → no source pin, and say why that is weaker), or tell the user the UI path (wiki page, section 5) if the API call is refused. Ask what to do with GitHub Actions workflows that run the same gates: keep (default), or `gh workflow disable <name>`. Never delete them.

## Report
Show the final checklist table, then the remaining user actions in order, each as one command or one UI path. If nothing remains: "Agent CI is ready: `implement` will run it automatically; after your own pushes run `/ci <PR>`."

**Friction check:** if any instruction here was ambiguous or forced an improvised step, record it per `../improve/capture.md`.
