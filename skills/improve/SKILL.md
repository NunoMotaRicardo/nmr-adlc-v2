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
- On demand: `/improve`, optionally with a PR number or Request number.
- Manual lesson: `/improve "<free text>"` skips collection and treats the text as the single suggestion; it is classified, scanned, capped and filed exactly like any other item.

## Configuration
Read `.sdlc/sdlc-config.yml` (missing → stop, tell the user to run `setup`):
- `self_improvement.{mode,plugin_repo,local_label,plugin_label,max_issues_per_session}` (defaults: `ask`, `NunoMotaRicardo/nmr-adlc-v2`, `self-improvement`, `plugin-feedback`, `3`). `mode: off` → report suggestions in text only and stop.
- `identities.improver`, falling back to `identities.pm`, falling back to the default `gh` user. Use `GH_TOKEN="$($token_cmd)"`. Never read tokens from files.

## Process
1. **Collect** — gather the `Suggested .sdlc/ updates:` and `Suggested plugin improvements:` lines from the Request's agent reports (coder, tester, reviewer, diagnose, final reports, PR comments), plus any lesson the user gave. Pass **references** (issue/PR numbers), not contents.
2. **Classify and draft** — delegate to `agents/improver.md`, which returns a table of items: `{scope: local|plugin, kind, target file, minimal change, evidence, duplicate-of?}`.
   - Drop one-off bugs and internal details (nothing structural changed).
   - **Structural** = new module/layer/area, new pattern or convention, changed shared contract, new integration, build/CI/tooling change, or a lesson affecting future work.
3. **Cap** — file at most `max_issues_per_session` issues in this run (local and plugin combined, new issues only; duplicate comments do not count). Rank by impact; print the remaining drafts in the report instead of filing them.
4. **Local items** — file one issue per coherent change in this repo, label `self-improvement`, using `work-item.yml` headings (target file under `.sdlc/` or `<specs>/`, minimal edit, ACs). These are normal coding sub-issues: they go through `pm` → `implement`. Edits to `.sdlc/` files follow the evolution rules below and are applied by `setup` in **update mode**; they are never committed directly.
5. **Plugin items** — the plugin repo is **public**. For each item:
   1. **Dedupe** — search `plugin_repo` first (`gh issue list --repo <plugin_repo> --search "<keywords>" --state all`); if a match exists, comment with new (scanned) evidence instead of filing.
   2. **Draft** to match the public form `templates/github/ISSUE_TEMPLATE/plugin-feedback.yml`, with these sections in order: **Kind** (`gap` | `bug` | `improvement`), **Affected** (skill, agent or template, or `unsure`), **Version** (plugin version from its manifest), **Problem**, **Evidence**, **Proposed change** (optional). Title is a generic one-line summary.
   3. **Safety scan** — before showing or filing, scan the whole draft (title and body). Block: the consuming repo's slug, owner and name (from `github.*`, `project_repo`, `repos.yml`); absolute or home-relative paths; any URL; issue/PR IDs (`#123`, `owner/repo#123`); token-like strings (`ghp_`, `ghs_`, `github_pat_`, `sk-`, `AKIA`, `Bearer ...`, long base64/hex runs); emails. For each hit either **redact** it (replace with a generic placeholder such as `<repo>` or `<path>`) or, if redaction would change the meaning, **abort that draft and show the user** the offending text. Re-scan after redaction; file only a clean draft.
   4. **File** — `mode: ask`: show every scanned draft and file only after the user confirms. `mode: auto` (opt-in): file directly after a clean scan. Use `gh issue create --repo <plugin_repo> --label <plugin_label>` with the body; never construct or hand out a prefilled issue URL.
   5. **Fallback** — if `gh` is unauthenticated, the token cannot be minted, or filing fails, print the scanned draft in full (title and body) for the user to file by hand, and say why. Do not retry in a loop.
   See [capture.md](capture.md) for the producer-side friction check that creates these suggestions.
6. **Report** — one short list: issues filed (links), duplicates commented, drafts printed (cap, fallback or aborted scan) and items dropped, with reasons.

## Evolution rules for `.sdlc/` edits
- Edit **in place** and minimally; never delete an existing fact without human confirmation.
- Mark each change `<!-- Updated: YYYY-MM-DD — reason -->`.
- Respect hot/cold: keep `.sdlc/` files small; push detail to `<specs>/` or a cold file.
- Never edit plugin skills, agents or templates from a consuming repo — that is what `plugin-feedback` issues are for.

## Rules
- You never write application code, never commit or push, never edit plugin files.
- Every issue ends with `<sub>` `` `role: improver` · `tool: <tool>` · `model: <model>` `` `</sub>` (exact model that ran, else family + `unknown`).
- Silence is valid: if nothing structural changed and no plugin gap appeared, report "nothing to improve" and stop.
