# Quality gates — tasks

## Gates

- Commands: see `quality_gates.*` in `.sdlc/sdlc-config.yml`.
- CI: `.github/workflows/ci.yml` runs the same `make` targets.
- Security scanning (SAST / dependency audit): CodeQL in `.github/workflows/codeql.yml`; reviewers and the `security` skill defer to it.

## Merge requirements

Required checks: `ci`, `codeql`. One approving review; Code Owner review on `db/migrations/**`.
