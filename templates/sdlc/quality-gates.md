# Quality gates — <repo>

<!-- Prose companion to `quality_gates.*` in sdlc-config.yml. Runnable commands live ONLY there.
     Explains CI alignment, security scanning placement, and human merge requirements. -->

## Gates

- Commands: see `quality_gates.*` in `.sdlc/sdlc-config.yml` (`test`, `lint`, `format_check`, `type_check`, `security`).
- CI: `<.github/workflows/ci.yml>` runs the exact same commands so local and CI cannot disagree.
  With `ci.provider: agent`, the `ci` agent runs them in `ci.image` and posts the `<ci.status_context>` status instead; state the image and whether that status is a required check.
- Security scanning (SAST / dependency audit): put the deterministic CI command in `quality_gates.security` so `coder`/`tester` run it locally; name the tool and where it runs here. Reviewers and the on-demand `security` skill defer to it. `none` if the repo has no scanner.

## Merge requirements

<!-- Required status checks, review rules, branch protection, coverage thresholds, etc. -->

## Non-code repos (docs / ops / infra)

<!-- If `quality_gates` runs link-checking, YAML validation, or IaC linters (or is empty), state what
     stands in for code gates here. Delete this section for standard application repos. -->
