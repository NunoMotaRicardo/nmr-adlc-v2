# Quality gates — <repo>

<!-- Prose companion to `quality_gates.*` in sdlc-config.yml. Runnable commands live ONLY there.
     Explains CI alignment, security scanning placement, and human merge requirements. -->

## Gates

- Commands: see `quality_gates.*` in `.sdlc/sdlc-config.yml` (`test`, `lint`, `format_check`, `type_check`, `security`).
- CI: `<.github/workflows/ci.yml>` runs the exact same commands so local and CI cannot disagree.
  With `ci.provider: agent`, the `ci` agent runs them in `ci.image` and posts the `<ci.status_context>` status instead; state the image and whether that status is a required check.
- Security scanning (SAST / dependency audit): put the deterministic CI command in `quality_gates.security` so CI (and local fallback when no CI runs) executes it; name the tool and where it runs here. Reviewers and the on-demand `security` skill defer to it. `none` if the repo has no scanner.

## Local vs. CI (optional)

- **Default split (when CI runs full `quality_gates.*`):** `coder` runs new/affected unit tests plus fast static checks (`lint`, `format_check`, `type_check`, or the area's *Build and validate* command); `tester` runs its new adversarial + affected tests plus fast checks on touched test files. Full suites and slow checks (such as `security`) run in CI (`github` or `agent`).
- **Fallback (no CI):** both `coder` and `tester` run every configured `quality_gates.*` command verbatim locally.
- **Override:** <!-- To override the default split, state which gates must run locally (for example, "always run full `test` locally" or "run `security` locally because CI skips it"), or delete this section to use the default. -->

## Merge requirements

<!-- Required status checks, review rules, branch protection, coverage thresholds, etc. -->

## Non-code repos (docs / ops / infra)

<!-- If `quality_gates` runs link-checking, YAML validation, or IaC linters (or is empty), state what
     stands in for code gates here. Delete this section for standard application repos. -->
