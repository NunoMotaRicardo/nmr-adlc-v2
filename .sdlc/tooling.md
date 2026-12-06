# Tooling — nmr-adlc-v2

## Setup (run in every fresh worktree)

```bash
none
```

## Running things

- Validate: `scripts/check-versions.sh`
- Release (local only, never pushes): `scripts/release.sh X.Y.Z` from a clean `main` after adding a `CHANGELOG.md` entry
- Required tools: `bash`, `git`, `gh`, `python3`

## GitHub

- Board / project: none.
- Auth: `gh auth status`. Role bots: `adlc-bot-token <role>` (config in `~/.config/adlc-bots/`).

## Secrets & environment

- `ADLC_BOTS_DIR` (optional override for the bot config folder). No values are stored in this repo.
