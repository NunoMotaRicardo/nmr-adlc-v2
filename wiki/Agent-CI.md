# Agent CI — Setup & Install

Agent CI (`ci.provider: agent`) replaces GitHub-hosted CI with the **`ci` agent**. The agent runs your repo's checks in a throwaway container **on the machine where your AI tool runs** and posts the result to the PR as a commit status (`adlc/ci`). How it fits the delivery loop is described in [Implementation Loop → Agent CI](Implementation-Loop#agent-ci-ciprovider-agent).

There is **no runner service to deploy**: no daemon to register with GitHub, no webhook and no open port. The agent starts one short-lived container per command and removes it when the command finishes. What you install is a **container engine** (Podman by default, or Docker) and, usually, a **CI image** holding your toolchain.

## Quick path: `/ci-setup`

Run **`/ci-setup`** in the repo (or choose *agent* in `/setup`). It goes through every step on this page in order, checks what is already done, does what needs no root after asking you, and gives you the exact command for anything that needs `sudo` or GitHub admin rights. Re-run it at any time, for example on a new machine. The rest of this page is the manual path and the reference.

The engine part uses the plugin's helper script `scripts/adlc-ci-engine`. It is per machine, so it stays in the plugin and is never copied into `.sdlc/`; a script in the repo could be changed by any PR and then run with `sudo`.

| Command | Needs root | Does |
|---|---|---|
| `adlc-ci-engine check [docker\|podman]` | No | Lists `OK` / `MISSING` / `INFO` for OS, engine, rootless mode, subordinate ID ranges, reachability and the user flags agent CI will use |
| `adlc-ci-engine install` | **Yes**: run it yourself in a terminal | Installs rootless Podman (pacman, apt, dnf, zypper or apk) and adds your subordinate ID ranges if missing. It prints every `sudo` command and asks first, and never touches the `docker` group |
| `adlc-ci-engine verify [docker\|podman] [image]` | No | Runs one throwaway container with agent CI's exact flags, and checks file ownership and that `--network none` is offline |
| `adlc-ci-engine flags docker\|podman` | No | Prints the user-mapping flags; the `ci` agent calls this |

Run it by its path inside the installed plugin; `/ci-setup` prints the full command for you.

> Keep `ci.provider: github` (the default) if you want CI to run on every push, including human pushes, without an agent session. Agent CI only runs on pushes the agents make, or when you run `/ci <PR>`.

---

## 1. Install a container engine

Use the engine on the machine (or devbox) where Claude Code, Codex, Cursor, Gemini CLI or Antigravity runs.

| Platform | Recommended | Notes |
|---|---|---|
| Linux | **Rootless Podman** (default), or rootless Docker | No root daemon, and a container escape lands as your own user. Rootful Docker works too, but see the warning below. |
| macOS | Podman Desktop, or Docker Desktop, OrbStack or Colima | They run a Linux VM; bind mounts of your home directory work by default. |
| Windows | Podman Desktop or Docker Desktop with the WSL 2 backend | Run your AI tool **inside WSL** so paths and permissions match. |

Install it from the official instructions for your OS (Podman: podman.io/docs/installation; Docker: docs.docker.com/engine/install, and *Rootless mode* for rootless). On most Linux distributions Podman is one package (`podman`) and rootless by default.

> **Warning: the `docker` group is root-equivalent.** Adding your user to the `docker` group of a rootful daemon lets anything running as you, including an agent, become root on the host. Prefer rootless Docker or Podman. If you use rootful Docker anyway, keep this machine dedicated to development.

CI steps run with `--init`, so that the time limit can stop them. Podman needs `catatonit` for this; most distro packages install it with Podman, and if yours does not, install the `catatonit` package. Docker has it built in.

### Verify

```bash
podman info          # or: docker info
```

```bash
podman run --rm docker.io/library/hello-world          # or: docker run --rm hello-world
```

Then check the mode the agent will detect:

```bash
podman info --format '{{.Host.Security.Rootless}}'   # true for rootless Podman
```

```bash
docker info --format '{{.SecurityOptions}}'          # contains "rootless" for rootless Docker
```

The agent picks its user flags from this, so files the container writes stay owned by you:

| Engine mode | Flags the agent uses |
|---|---|
| Rootful Docker or Podman | `--user <your uid>:<your gid>` |
| Rootless Docker | `--user 0:0` (container root is your unprivileged user) |
| Rootless Podman | `--userns=keep-id --user <your uid>:<your gid>` |

### Allow the agent to call the engine

- **Claude Code:** allow `podman` (or `docker`) commands in your permission settings, or approve the first run. If you use the Bash sandbox, let it reach the engine socket (`$XDG_RUNTIME_DIR/podman/podman.sock`, `$XDG_RUNTIME_DIR/docker.sock` or `/var/run/docker.sock`).
- **Antigravity / other sandboxed tools:** engine calls need host access, the same as `adlc-bot-token` and `git push` (see [Installation & Setup](Installation-and-Setup)).
- **Codex, Cursor, Gemini CLI:** allow the engine command in the tool's command allowlist.

---

## 2. Choose or build the CI image

Every command runs in `ci.image`, so it must already contain everything your checks need: the language runtime, build tools, **`git`** (many test and version tools call it), and any system libraries. The agent never installs system packages, because containers run without root capabilities.

### Option A — an official image

Fine when your checks only need the language toolchain. Prefer the full (non-`slim`) variants, which include `git`:

| Stack | Example image |
|---|---|
| Node.js | `docker.io/library/node:22-bookworm` |
| Python | `docker.io/library/python:3.12-bookworm` |
| Go | `docker.io/library/golang:1.23-bookworm` |
| Rust | `docker.io/library/rust:1-bookworm` |
| Java | `docker.io/library/eclipse-temurin:21-jdk` |

Write the registry in full (`docker.io/library/...`), because Podman may not resolve short names. Pin it by digest so a retagged image can't change your CI silently:

```bash
podman pull docker.io/library/node:22-bookworm
```

```bash
podman image inspect --format '{{index .RepoDigests 0}}' docker.io/library/node:22-bookworm
```

Use the printed `docker.io/library/node@sha256:...` value as `ci.image`.

### Option B — your own image

Use this when you need extra tools (for example `uv`, `pnpm`, `shellcheck`, a database client or headless browsers). Keep the Dockerfile in the repo so the image is reviewable, for example `ci/Dockerfile`:

```dockerfile
FROM docker.io/library/python:3.12-bookworm
RUN apt-get update \
 && apt-get install -y --no-install-recommends git shellcheck \
 && rm -rf /var/lib/apt/lists/*
RUN pip install --no-cache-dir uv==0.5.11
```

Build it, giving it a version tag you bump on every change:

```bash
podman build -t local/myrepo-ci:1 ci/
```

Set `ci.image: "local/myrepo-ci:1"`. A locally built image has no registry digest. To share it across machines, push it to a registry you control and pin it by digest. The agent **never builds images**: rebuild by hand when the Dockerfile changes, and record the rebuild command in `.sdlc/tooling.md`.

---

### Caching dependencies (optional)

Every step runs in a new container from a fresh checkout, so without a cache each run downloads and compiles everything again. The only place for a cache is the image: `/ci-setup` offers to bake dependencies from your lockfiles into `ci/Dockerfile`. The rules it follows (what must stay in the checkout, ownership, image tags, how to verify) are in *Caching in the CI image* in `skills/ci-setup/SKILL.md`.

## 3. Configure the repo

Run `/setup` and choose **agent** at the *CI provider* step. It checks the engine, proposes an image, and fills in the block. Or edit `.sdlc/sdlc-config.yml` yourself:

```yaml
ci:
  provider: agent
  engine: podman                # podman (default) | docker
  image: "docker.io/library/node@sha256:<digest>"
  setup: "npm ci"               # dependency install, the only phase with network by default
  network: setup-only           # setup-only | on | off
  timeout_minutes: 30           # per command, not counting the wait for the host lock
  status_context: "adlc/ci"
  steps:                        # omit to run every quality_gates.* entry
    - gate: lint
    - gate: test
    - run: "npm run build"
```

How a run works:
- **One container at a time per host.** Each command waits for a host-wide lock (`scripts/adlc-ci-lock`), so concurrent runs (any repo, same user) take turns instead of competing for CPU. A queued run shows as `pending` on GitHub. Needs `flock` (standard on Linux); without it, runs are not serialised.
- **Fresh checkout every run.** The agent clones the PR head commit into a temporary folder, so dependencies are installed again on every run. Keep `setup` deterministic and fast (lockfile installs such as `npm ci`, `uv sync --frozen`, `go mod download`).
- **`HOME` is `/work/.ci-home`**, inside the checkout. Anything `setup` installs into the checkout or `HOME` (`node_modules`, `.venv`, `~/.local`, `~/go/pkg/mod`, `~/.cargo`) is still there when the offline steps run. Global installs into system paths fail, because there is no root.
- **No network after `setup`** with `setup-only`. If tests need the network (calling real services, downloading fixtures), mock them (or set `network: on`). Gates that need live network access — such as dependency audits (`npm audit`, `pip-audit`, `govulncheck`, `cargo audit`) — belong either in a separate GitHub Actions workflow or backed by an offline advisory database/cache fetched during `ci.setup`.
- **Process limit (`--pids-limit 2048`).** Containers run with a hard limit of 2048 processes/threads. On many-core hosts, thread-heavy runtimes and test runners (BLAS/OpenMP, Tokio/Rayon, JVM, `pytest-xdist`, `cargo test`, `go test`) can hit the limit and hang or fail. Cap workers and thread pools in your `ci.steps` command (for example `OMP_NUM_THREADS=1`, `OPENBLAS_NUM_THREADS=1`, `RAYON_NUM_THREADS=4`, `pytest -n 4`, `go test -p 4`, `cargo test -- --test-threads=4`).
- **No secrets.** No environment variables or credentials from your host are passed in. Steps that need secrets don't fit agent CI; keep those on GitHub Actions.
- **Config is read from the default branch.** Commit and merge the `ci` block first; a PR can't change its own CI.

Commit the config (and `ci/Dockerfile` if you have one) through a normal PR.

---

## 4. The `ci` bot (recommended)

The agent posts the status and comment as `identities.ci`, else `identities.tester`, else your own `gh` login. Use a **dedicated `<prefix>-ci` App**. The point of a required check is that whoever writes the code can't mark it green. With the tester fallback, the same App that pushes test commits could also post `success`; with your own login, any of your sessions could. Only a dedicated App can be pinned as the check's *expected source* (step 5).

**Permissions.** It needs very little, because the agent fetches code with your local git credentials, not the App token:

| Repository permission | Access | Why |
|---|---|---|
| Commit statuses | Read & write | Post `pending` / `success` / `failure` and read them back |
| Pull requests | Read & write | Read the PR head SHA and author; post the results comment |
| Metadata | Read | Mandatory for every App (set automatically) |

Nothing else: no `Contents`, `Checks`, `Actions`, `Workflows`, `Issues` or `Administration`, so a leaked `ci` token can't push code, merge or change settings. Conversely, **no other role App should have `Commit statuses: write`**. `reviewer` and `pm` hold `Commit statuses: Read` (and `Checks: Read`); coder and tester need none.

**Baseline runs post only the status.** `/ci baseline` runs the steps on the default branch head (`implement` does this itself when the base CI state is `none`, for example after a squash merge). A run on the default branch head (see `implement`'s base CI check) has no PR to comment on. The `ci` bot posts the commit status and skips the PR comment; it never needs `Contents: write` or a commit comment, so it stays least-privilege.

**Steps:**
1. GitHub → **Settings → Developer settings → GitHub Apps → New GitHub App**:
   - Name `<prefix>-ci`; any homepage URL (e.g. the repo URL).
   - **Webhook → Active**: off.
   - Repository permissions as in the table above.
   - **Where can this App be installed?** Only on this account.
   - Optional: give it a distinct avatar so its statuses are easy to spot.
2. **Generate a private key**, then save it as `~/.config/adlc-bots/ci.pem` (`chmod 600`).
3. **Install App** → only the repos that use agent CI.
4. Run `/setup bots` (or `/ci-setup`, step 7). It writes `~/.config/adlc-bots/ci.json`, mints a test token, checks that the installation reaches the repo, and adds `identities.ci` (`git_name`, `git_email`, `token_cmd: "adlc-bot-token ci"`) to `.sdlc/sdlc-config.yml`.
5. Merge that config change. The agents read `identities` from the default branch only.

**Fallback without a new App:** add `Commit statuses: Read & write` to the tester App and accept the permission change on each installation. Agent CI works, but the required check can't be pinned to a source that doesn't also push code.

---

## 5. Require the status on the default branch

Without this, nothing on GitHub stops a red or missing CI from being merged by hand; only the `reviewer` agent enforces it.

**Settings → Rules → Rulesets** (or **Branches → Branch protection**) on your default branch → **Require status checks to pass** → add **`adlc/ci`** and set its source to the **`<prefix>-ci` App**. With the source pinned, a status of the same name from any other App or user, including you, doesn't count.

The context appears in the picker only after it has been posted once, so run step 6 first. `/setup` can make this change for you with your own `gh` login (admin), never a bot.

If GitHub Actions workflows run the same gates, decide what to do with them: keep them for now (both run), or disable them with `gh workflow disable <workflow>`. Don't delete them until agent CI has worked for a while.

---

## 6. Dry run and first PR

1. **Local dry run (no GitHub writes):** `/ci <branch>` runs everything on a local ref and prints the report.
2. **On a PR:** `/ci <PR>`. Expect a pending `adlc/ci` status on the head commit, then success or failure, and a comment listing each step with the failing log tails. Full logs of failing steps stay on the CI host under `~/.local/state/adlc-ci/<owner>-<repo>/` (or `$XDG_STATE_HOME`); delete old ones yourself.
3. From then on, `implement` runs it automatically after every agent push. After pushing to a PR yourself, run `/ci <PR>`.

---

## Troubleshooting

| Symptom | Cause and fix |
|---|---|
| `container engine unavailable` | `podman info` / `docker info` fails inside the agent's shell: start the engine, check `DOCKER_HOST`, or allow socket access in the tool's sandbox (step 1). |
| `Permission denied` writing to `/work`, or files you can't delete afterwards | User mapping doesn't match the engine mode. Check the mode commands in step 1. On a shared host, mixed rootful and rootless setups are the usual cause. |
| `git: not found`, `make: not found` | The image lacks the tool: use a non-`slim` image or build your own (step 2). |
| `setup` succeeds but tests can't find dependencies | They were installed outside the checkout or `HOME` (for example a system `pip install`). Install with `--user`, into a project venv, or into `node_modules`. |
| Tests or audits fail with DNS or connection errors | Steps run offline under `network: setup-only`. Mock network calls in tests; keep live-network gates (such as dependency audits) on GitHub Actions, fetch an offline cache in `ci.setup`, or set `network: on`. |
| Test suite hangs or hits `Resource temporarily unavailable` / `can't start new thread` | Container runs with `--pids-limit 2048`. Cap test workers and runtime thread pools in the step command (e.g. `OMP_NUM_THREADS=1`, `pytest -n 4`, `go test -p 4`). |
| Run stays `pending` with no container | It is waiting for another CI run on this host (the step log says so). It starts when that one's command ends. |
| `timed out` | Raise `timeout_minutes`, or split the step. |
| `NEEDS_CONFIRMATION <sha>` | The PR author isn't trusted (owner or role bot). Review the PR, then confirm that SHA to `/ci`. |
| Status stays `pending` on GitHub | The run was interrupted before the final status. Run `/ci <PR>` again: a `pending` status with no queued step and no running CI container for that commit is treated as stale and overwritten. A run killed while the agent is alive posts a final `error` status instead. |
| Required check `adlc/ci` waits forever after a human push | Expected: run `/ci <PR>`. |
| Disk fills up | Old images and build cache: `podman image prune` / `docker image prune` (add `-a` to also remove unused tagged images). |
