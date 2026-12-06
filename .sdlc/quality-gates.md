# Quality gates — nmr-adlc-v2

## Gates

- Commands: see `quality_gates.*` in `.sdlc/sdlc-config.yml` (only `lint`: `scripts/check-versions.sh`).
- CI: `.github/workflows/ci.yml` runs the same script on every PR and on `main`.
- Security scanning: none (no application code). Skills and templates are instructions executed by other people's agents, so every change is human-reviewed via `CODEOWNERS`.

## Merge requirements

- CI green; `CODEOWNERS` review on `.github/`, `.sdlc/`, `skills/`, `agents/`, `templates/`, `scripts/` and the contract.
- `review.auto_merge` is disabled.
- Before a release: `scripts/check-versions.sh` and a grep for leaked project-specific names and IDs.

## Non-code repos (docs / ops / infra)

Stands in for code gates: manifest/version validation (`scripts/check-versions.sh`), the leak grep, and human review of every instruction change.
