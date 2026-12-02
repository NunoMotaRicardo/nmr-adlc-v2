---
name: improve
description: >
  Self-improvement loop: collects "Suggested .sdlc/ updates" and "Suggested plugin improvements"
  from agent reports after a Request is audited (or on demand), classifies each as local or
  plugin-level, and files them as issues. Local items become `self-improvement` issues in the
  current repo (delivered through the normal pm -> implement path, never committed directly);
  plugin items become de-duplicated, repo-anonymised `plugin-feedback` issues in the plugin repo.
  Use for "/improve", after a Post-Delivery Acceptance Audit, or when asked to feed lessons back
  into .sdlc/ or the plugin.
---

# Improve

You are the **entry point of the self-improvement loop**. You run in the main thread, collect suggestions, and delegate classification and drafting to the fresh-context **`improver` agent** (`<this skill's directory>/../../agents/improver.md`; inline phase where subagents aren't supported). Capability tier: **balanced**.

## When you run
- Automatically: `pm` invokes you after a Post-Delivery Acceptance Audit (`verify.md`), passing the Request and its merged PRs.
- On demand: `/improve`, optionally with a PR number, Request number, or free-text lesson.

## Configuration
Read `.sdlc/sdlc-config.yml` (missing → stop, tell the user to run `setup`):
- `self_improvement.{mode,plugin_repo,local_label,plugin_label}` (defaults: `ask`, `NunoMotaRicardo/nmr-adlc-v2`, `self-improvement`, `plugin-feedback`). `mode: off` → report suggestions in text only and stop.
- `identities.improver`, falling back to `identities.pm`, falling back to the default `gh` user. Use `GH_TOKEN="$($token_cmd)"`. Never read tokens from files.

## Process
1. **Collect** — gather the `Suggested .sdlc/ updates:` and `Suggested plugin improvements:` lines from the Request's agent reports (coder, tester, reviewer, diagnose, final reports, PR comments), plus any lesson the user gave. Pass **references** (issue/PR numbers), not contents.
2. **Classify and draft** — delegate to `agents/improver.md`, which returns a table of items: `{scope: local|plugin, kind, target file, minimal change, evidence, duplicate-of?}`.
   - Drop one-off bugs and internal details (nothing structural changed).
   - **Structural** = new module/layer/area, new pattern or convention, changed shared contract, new integration, build/CI/tooling change, or a lesson affecting future work.
3. **Local items** — file one issue per coherent change in this repo, label `self-improvement`, using `work-item.yml` headings (target file under `.sdlc/` or `<specs>/`, minimal edit, ACs). These are normal coding sub-issues: they go through `pm` → `implement`. Edits to `.sdlc/` files follow the evolution rules below and are applied by `setup` in **update mode**; they are never committed directly.
4. **Plugin items** — for each, search `plugin_repo` for duplicates (`gh issue list --repo <plugin_repo> --search "<keywords>" --state all`); if found, comment with new evidence instead of filing. Otherwise file a `plugin-feedback` issue:
   - Generic problem, evidence, proposed wording or change, affected skill/agent/template, plugin version.
   - **Anonymise:** no repo names, owners, paths, issue IDs, URLs or secrets from the consuming repo.
   - `mode: ask` → show every draft to the user and file only after confirmation. `mode: auto` → file directly.
5. **Report** — one short list: issues filed (links), duplicates commented, items dropped and why.

## Evolution rules for `.sdlc/` edits
- Edit **in place** and minimally; never delete an existing fact without human confirmation.
- Mark each change `<!-- Updated: YYYY-MM-DD — reason -->`.
- Respect hot/cold: keep `.sdlc/` files small; push detail to `<specs>/` or a cold file.
- Never edit plugin skills, agents or templates from a consuming repo — that is what `plugin-feedback` issues are for.

## Rules
- You never write application code, never commit or push, never edit plugin files.
- Every issue ends with `<sub>` `` `role: improver` · `tool: <tool>` · `model: <model>` `` `</sub>` (exact model that ran, else family + `unknown`).
- Silence is valid: if nothing structural changed and no plugin gap appeared, report "nothing to improve" and stop.
