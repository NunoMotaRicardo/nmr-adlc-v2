# Quality gates — <repo>

<!-- Prose companion to `quality_gates.*` in sdlc-config.yml. Runnable commands live ONLY there.
     Explains CI alignment, security scanning placement, and human merge requirements. -->

## Gates

- Commands: see `quality_gates.*` in `.sdlc/sdlc-config.yml` (`test`, `lint`, `format_check`, `type_check`).
- CI: `<.github/workflows/ci.yml>` runs the exact same commands so local and CI cannot disagree.
- Security scanning (SAST / dependency audit): `<tool and where it runs — reviewers and the `security` skill defer to it, or none>`.

## Merge requirements

<!-- Required status checks, review rules, branch protection, coverage thresholds, etc. -->

## Non-code repos (docs / ops / infra)

<!-- If `quality_gates` runs link-checking, YAML validation, or IaC linters (or is empty), state what
     stands in for code gates here. Delete this section for standard application repos. -->
