# Tooling — <repo>

<!-- Environment bootstrap and operational commands for this repository.
     A fresh git worktree has no installed dependencies, so the Setup command runs first in every worktree. -->

## Setup (run in every fresh worktree)

```bash
<install command, e.g. uv sync --extra dev | npm ci | go mod download | cargo fetch | none>
```

## Running things

- Run the app / services / validators: `<command>`
- Query local data or invoke the service directly (for local diagnosis/reproduction): `<command>`
- Required tools and versions: `<runtime, package manager, CLIs>`

## GitHub

- Board / project: `<number and name, or none>`. IDs live in `.sdlc/sdlc-config.yml`; re-derive with
  `gh project field-list <n> --owner <owner> --format json` if a call 404s.
- Auth: `gh auth status`; board moves need `gh auth refresh -s read:project -s write:project`.

## Secrets & environment

<!-- Names of required environment variables and where they come from. NEVER put values here. -->
