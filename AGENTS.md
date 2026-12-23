# nmr-adlc-v2 — developer lifecycle plugin

Tool-neutral skills for the full dev lifecycle (brainstorm → research → plan/PM → implement → PR review, plus diagnose, prototype and repo setup). Published via the `nmr-plugins` marketplace (https://github.com/NunoMotaRicardo/nmr-plugins) to Claude Code, Codex, Copilot CLI, Gemini CLI, Antigravity and Cursor.

`CLAUDE.md` is a symlink to this file. Edit `AGENTS.md` only.

## Principles
- Skills are Agent Skills folders (`skills/<name>/SKILL.md`); folder name == frontmatter `name`.
- Skills must work in any repo: no project names, owners, IDs or domain assumptions. Repo-specific values live in the target repo's `.sdlc/` (see `docs/sdlc-contract.md`).
- Tool-neutral wording: delegate to subagents where supported, otherwise run the brief inline.
- Never read tokens from files; on missing `gh` scopes, tell the user to run `gh auth refresh`.

## Layout
```
skills/<name>/             one skill each (+ supporting briefs next to SKILL.md)
agents/<name>.md           dedicated fresh-context agent definitions (pm, coder, tester, reviewer, improver, ci)
templates/sdlc/            templates the `setup` skill copies into a target repo's .sdlc/
templates/github/          GitHub Issue Form and PR templates copied into .github/ by role
docs/sdlc-contract.md      reference for the .sdlc contract
assets/                    plugin icons (icon.svg, logo.png)
.antigravity-plugin/       Antigravity manifest
.claude-plugin/            Claude Code & Copilot CLI manifest
.codex-plugin/             Codex manifest
.cursor-plugin/            Cursor manifest
gemini-extension.json      Gemini CLI manifest
scripts/                   check-versions.sh, release.sh, adlc-bot-token, read-default-config.sh, test-read-default-config.sh, adlc-ci-engine, test-adlc-ci-engine.sh, adlc-base-ci-state, test-adlc-base-ci-state.sh, adlc-ci-lock, test-adlc-ci-lock.sh, check-wording.sh, test-check-wording.sh, check-agent-tokens.sh, test-check-agent-tokens.sh, check-push-recipe.sh, test-check-push-recipe.sh
wiki/                      documentation, mirrored to the GitHub wiki
```

## Conventions
- A config key used by a skill must appear in `templates/sdlc/sdlc-config.yml` and `docs/sdlc-contract.md`. Keep them in sync.
- All five manifests carry the same name and SemVer version; never hand-edit versions — add a `CHANGELOG.md` entry under `## [Unreleased]` and run `scripts/release.sh X.Y.Z` (it does not push). Do not add a root `plugin.json` (it shadows `.antigravity-plugin/plugin.json`).
- Wording that must stay identical across files (the size rule: "including tests and specs", never "(tests included)") is guarded by `scripts/check-wording.sh`, which `scripts/check-versions.sh` runs; add a phrase there when a rule is repeated in several files.
- Before release, run `scripts/check-versions.sh` and grep for leaked project-specific names and IDs.

## Wiki
- `wiki/` is the source of truth; `Home.md` is the landing page. Do not edit the GitHub wiki directly: `wiki-sync` overwrites it on push to `main`.
- First-time setup: enable Wikis in repo settings and create one page by hand so the wiki repo exists.
