# Agent CI — Setup & Install

Agent CI (`ci.provider: agent`) replaces GitHub-hosted CI with the **`ci` agent**. The agent runs your repo's checks in a throwaway container **on the machine where your AI tool runs** and posts the result to the PR as a commit status (`adlc/ci`). How it fits the delivery loop is described in [Implementation Loop → Agent CI](Implementation-Loop#agent-ci-ciprovider-agent).

There is **no runner service to deploy**: no daemon to register with GitHub, no webhook and no open port. The agent starts one short-lived container per command and removes it when the command finishes. What you install is a **container engine** (Docker or Podman) and, usually, a **CI image** holding your toolchain.

> Keep `ci.provider: github` (the default) if you want CI to run on every push, including human pushes, without an agent session. Agent CI only runs on pushes the agents make, or when you run `/ci <PR>`.

---

## 1. Install a container engine

Use the engine on the machine (or devbox) where Claude Code, Codex, Cursor, Gemini CLI or Antigravity runs.

| Platform | Recommended | Notes |
|---|---|---|
| Linux | **Rootless Podman** or **rootless Docker** | No root daemon, and a container escape lands as your own user. Rootful Docker works too, but see the warning below. |
| macOS | Docker Desktop, OrbStack, Colima or Podman Desktop | They run a Linux VM; bind mounts of your home directory work by default. |
| Windows | Docker Desktop or Podman Desktop with the WSL 2 backend | Run your AI tool **inside WSL** so paths and permissions match. |

Install it from the official instructions for your OS (Docker: docs.docker.com/engine/install, and *Rootless mode* for rootless; Podman: podman.io/docs/installation). On most Linux distributions Podman is one package (`podman`) and rootless by default.

> **Warning: the `docker` group is root-equivalent.** Adding your user to the `docker` group of a rootful daemon lets anything running as you, including an agent, become root on the host. Prefer rootless Docker or Podman. If you use rootful Docker anyway, keep this machine dedicated to development.

### Verify

```bash
docker info          # or: podman info
```

```bash
docker run --rm hello-world          # or: podman run --rm docker.io/library/hello-world
```

Then check the mode the agent will detect:

```bash
docker info --format '{{.SecurityOptions}}'          # contains "rootless" for rootless Docker
```

```bash
podman info --format '{{.Host.Security.Rootless}}'   # true for rootless Podman
```

The agent picks its user flags from this, so files the container writes stay owned by you:

| Engine mode | Flags the agent uses |
|---|---|
| Rootful Docker or Podman | `--user <your uid>:<your gid>` |
| Rootless Docker | `--user 0:0` (container root is your unprivileged user) |
| Rootless Podman | `--userns=keep-id --user <your uid>:<your gid>` |

### Allow the agent to call the engine

- **Claude Code:** allow `docker` (or `podman`) commands in your permission settings, or approve the first run. If you use the Bash sandbox, let it reach the engine socket (`/var/run/docker.sock`, `$XDG_RUNTIME_DIR/docker.sock` or `$XDG_RUNTIME_DIR/podman/podman.sock`).
- **Antigravity / other sandboxed tools:** engine calls need host access, the same as `adlc-bot-token` and `git push` (see [Installation & Setup](Installation-and-Setup)).
- **Codex, Cursor, Gemini CLI:** allow the engine command in the tool's command allowlist.

---

## 2. Choose or build the CI image

Every command runs in `ci.image`, so it must already contain everything your checks need: the language runtime, build tools, **`git`** (many test and version tools call it), and any system libraries. The agent never installs system packages, because containers run without root capabilities.

### Option A — an official image

Fine when your checks only need the language toolchain. Prefer the full (non-`slim`) variants, which include `git`:

| Stack | Example image |
|---|---|
| Node.js | `node:22-bookworm` |
| Python | `python:3.12-bookworm` |
| Go | `golang:1.23-bookworm` |
| Rust | `rust:1-bookworm` |
| Java | `eclipse-temurin:21-jdk` |

Pin it by digest so a retagged image can't change your CI silently:

```bash
docker pull node:22-bookworm
```

```bash
docker image inspect --format '{{index .RepoDigests 0}}' node:22-bookworm
```

Use the printed `node@sha256:...` value as `ci.image`.

### Option B — your own image

Use this when you need extra tools (for example `uv`, `pnpm`, `shellcheck`, a database client or headless browsers). Keep the Dockerfile in the repo so the image is reviewable, for example `ci/Dockerfile`:

```dockerfile
FROM python:3.12-bookworm
RUN apt-get update \
 && apt-get install -y --no-install-recommends git shellcheck \
 && rm -rf /var/lib/apt/lists/*
RUN pip install --no-cache-dir uv==0.5.11
```

Build it, giving it a version tag you bump on every change:

```bash
docker build -t local/myrepo-ci:1 ci/
```

Set `ci.image: "local/myrepo-ci:1"`. A locally built image has no registry digest. To share it across machines, push it to a registry you control and pin it by digest. The agent **never builds images**: rebuild by hand when the Dockerfile changes, and record the rebuild command in `.sdlc/tooling.md`.

---

## 3. Configure the repo

Run `/setup` and choose **agent** at the *CI provider* step. It checks the engine, proposes an image, and fills in the block. Or edit `.sdlc/sdlc-config.yml` yourself:

```yaml
ci:
  provider: agent
  engine: docker                # docker | podman
  image: "node@sha256:<digest>"
  setup: "npm ci"               # dependency install, the only phase with network by default
  network: setup-only           # setup-only | on | off
  timeout_minutes: 30           # per command
  status_context: "adlc/ci"
  steps:                        # omit to run every quality_gates.* entry
    - gate: lint
    - gate: test
    - run: "npm run build"
```

How a run works:
- **Fresh checkout every run.** The agent clones the PR head commit into a temporary folder, so dependencies are installed again on every run. Keep `setup` deterministic and fast (lockfile installs such as `npm ci`, `uv sync --frozen`, `go mod download`).
- **`HOME` is `/work/.ci-home`**, inside the checkout. Anything `setup` installs into the checkout or `HOME` (`node_modules`, `.venv`, `~/.local`, `~/go/pkg/mod`, `~/.cargo`) is still there when the offline steps run. Global installs into system paths fail, because there is no root.
- **No network after `setup`** with `setup-only`. If tests need the network (calling real services, downloading fixtures), use `network: on`, or better, mock them.
- **No secrets.** No environment variables or credentials from your host are passed in. Steps that need secrets don't fit agent CI; keep those on GitHub Actions.
- **Config is read from the default branch.** Commit and merge the `ci` block first; a PR can't change its own CI.

Commit the config (and `ci/Dockerfile` if you have one) through a normal PR.

---

## 4. Bot identity (optional, recommended)

The agent posts the status and comment as `identities.ci`, else `identities.tester`, else your own `gh` login. A dedicated App keeps the status separate from code-pushing bots:

1. Create a GitHub App `<prefix>-ci` with **Repository permissions** `Commit statuses: Read & write`, `Pull requests: Read & write`, `Contents: Read`, and install it on the repo (same flow as [Installation & Setup → Separate GitHub Apps](Installation-and-Setup#setting-up-separate-github-apps--autonomous-merge)).
2. Save its key as `~/.config/adlc-bots/ci.pem` and run `/setup bots`. It writes `ci.json` and the `identities.ci` block (`token_cmd: "adlc-bot-token ci"`) and checks the installation.
3. If you skip this and fall back to the tester App, add `Commit statuses: Read & write` to the tester App and accept the permission change on its installation.

---

## 5. Require the status on the default branch

Without this, nothing on GitHub stops a red or missing CI from being merged by hand; only the `reviewer` agent enforces it.

**Settings → Rules → Rulesets** (or **Branches → Branch protection**) on your default branch → **Require status checks to pass** → add **`adlc/ci`**. If the UI offers a source for the check, choose the `<prefix>-ci` App, so only that App can satisfy it.

The context appears in the picker only after it has been posted once, so run step 6 first. `/setup` can make this change for you with your own `gh` login (admin), never a bot.

If GitHub Actions workflows run the same gates, decide what to do with them: keep them for now (both run), or disable them with `gh workflow disable <workflow>`. Don't delete them until agent CI has worked for a while.

---

## 6. Dry run and first PR

1. **Local dry run (no GitHub writes):** `/ci <branch>` runs everything on a local ref and prints the report.
2. **On a PR:** `/ci <PR>`. Expect a pending `adlc/ci` status on the head commit, then success or failure, and a comment listing each step with the failing log tails.
3. From then on, `implement` runs it automatically after every agent push. After pushing to a PR yourself, run `/ci <PR>`.

---

## Troubleshooting

| Symptom | Cause and fix |
|---|---|
| `container engine unavailable` | `docker info` / `podman info` fails inside the agent's shell: start the engine, check `DOCKER_HOST`, or allow socket access in the tool's sandbox (step 1). |
| `Permission denied` writing to `/work`, or files you can't delete afterwards | User mapping doesn't match the engine mode. Check the mode commands in step 1. On a shared host, mixed rootful and rootless setups are the usual cause. |
| `git: not found`, `make: not found` | The image lacks the tool: use a non-`slim` image or build your own (step 2). |
| `setup` succeeds but tests can't find dependencies | They were installed outside the checkout or `HOME` (for example a system `pip install`). Install with `--user`, into a project venv, or into `node_modules`. |
| Tests fail with DNS or connection errors | Steps run offline under `network: setup-only`. Mock the call or set `network: on`. |
| `timed out` | Raise `timeout_minutes`, or split the step. |
| `NEEDS_CONFIRMATION <sha>` | The PR author isn't trusted (owner or role bot). Review the PR, then confirm that SHA to `/ci`. |
| Status stays `pending` on GitHub | The run was interrupted before the final status. Run `/ci <PR>` again; it re-posts for the same commit. |
| Required check `adlc/ci` waits forever after a human push | Expected: run `/ci <PR>`. |
| Disk fills up | Old images and build cache: `docker image prune` / `podman image prune` (add `-a` to also remove unused tagged images). |
