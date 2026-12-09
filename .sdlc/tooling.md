# Tooling — nmr-adlc-v2

## Setup (run in every fresh worktree)

```bash
none
```

## Running things

- Validate: `scripts/check-versions.sh` (also runs `scripts/check-wording.sh` and the `scripts/test-*.sh` suites)
- Release (local only, never pushes): `scripts/release.sh X.Y.Z` from a clean `main` after adding a `CHANGELOG.md` entry
- Required tools: `bash`, `git`, `gh`, `python3`

## GitHub

- Board / project: GitHub Project v2 #8 (`github.project` in `.sdlc/sdlc-config.yml`); views are created in the UI (see the contract's *Type Labels & Board Views*). Board moves use the owner's `gh` session (user-owned project).
- Auth: `gh auth status`. Role bots: `adlc-bot-token <role>` (config in `~/.config/adlc-bots/`).

## Secrets & environment

- `ADLC_BOTS_DIR` (optional override for the bot config folder). No values are stored in this repo.
