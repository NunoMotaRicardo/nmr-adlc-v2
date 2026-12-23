# Repo structure — nmr-adlc-v2

Prompt/markdown plugin (no application code). Documentation folder paths live in `.sdlc/sdlc-config.yml` under `folders`; project rules are in `AGENTS.md`.

## Layers

| Layer / Area | Path | Responsibility |
|---|---|---|
| Skills | `skills/<name>/` | One Agent Skill each (`SKILL.md` plus supporting briefs) |
| Agents | `agents/` | Fresh-context agent definitions (pm, coder, tester, reviewer, improver, ci) |
| Templates | `templates/sdlc/`, `templates/github/` | Files `setup` copies into a consuming repo |
| Contract docs | `docs/sdlc-contract.md` | Normative `.sdlc/` contract; kept in sync with `templates/sdlc/sdlc-config.yml` |
| Manifests | `.claude-plugin/`, `.codex-plugin/`, `.cursor-plugin/`, `.antigravity-plugin/`, `gemini-extension.json` | One per host tool; identical name and SemVer |
| Scripts | `scripts/` | `check-versions.sh`, `check-wording.sh`, `check-agent-tokens.sh`, `check-push-recipe.sh`, `release.sh`, `adlc-bot-token`, `read-default-config.sh`, `adlc-ci-engine`, `adlc-ci-lock`, and their `test-*.sh` suites |
| Wiki | `wiki/` | User docs; source of truth for the GitHub wiki |

Dependency rule: skills reference agents, templates and the contract; nothing in `skills/` may name a consuming project, owner or ID.

## Where things live

- Primary artifacts: `skills/`, `agents/`, `templates/`
- Validators: `scripts/check-versions.sh` (manifests, versions, assets)
- Data at rest: none
- Documentation folders: see `folders` in `.sdlc/sdlc-config.yml` (`specs` is `null`: skills and the contract are the spec)

## Entry points

- A user invokes a skill (`/pm`, `/implement`, `/setup`, ...); skills delegate to agents. Releases: `CHANGELOG.md` entry, then `scripts/release.sh X.Y.Z` (never pushes).
