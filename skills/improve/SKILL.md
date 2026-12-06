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
1. **Collect** — gather the `Suggested .sdlc/ updates:` and `Suggested plugin improvements:` lines from the Request's agent reports (coder, tester, reviewer, diagnose, final reports, PR comments). For agent reports pass **references** (issue/PR numbers), not contents. A user-typed lesson (`/improve "<text>"`) is the exception: pass it to the improver as the lesson text, and when there is no Request take Evidence from the user's text, marked "reported by user".
2. **Classify and draft** — delegate to `agents/improver.md`, which returns a table of items: `{scope: local|plugin, change_type, target file, minimal change, evidence, duplicate-of?, needs-scan?}`.
   - Drop one-off bugs and internal details (nothing structural changed).
   - **Structural** = new module/layer/area, new pattern or convention, changed shared contract, new integration, build/CI/tooling change, or a lesson affecting future work.
   - `needs-scan` marks a draft the improver could not fully anonymise: it must be scanned and, if it still cannot be anonymised, printed and never filed.
3. **Dedupe** — for plugin items search `plugin_repo` first (`gh issue list --repo <plugin_repo> --search "<keywords>" --state all`); for local items search this repo with `local_label`. A match becomes a comment with new, scanned evidence (in `mode: ask`, show the comment and post it only after the user confirms), not a new issue. Dedupe runs before the cap and comments never consume a slot.
4. **Scan** — every draft and comment, including drafts that will only be printed (cap overflow, fallback, declined), passes the pre-filing safety scan defined in the Self-Improvement Loop section of `docs/sdlc-contract.md`. **Plugin-bound** drafts and comments get the full scan (identifiers, URLs, slugs, paths, secrets). **Local** `self-improvement` drafts go to the private repo, where issue/PR refs, URLs and repo names are legitimate evidence, so they are scanned for secrets only (tokens, keys, emails). Redact each hit, or abort that draft and show the user the offending text; re-scan after redaction. Plugin issues go to a **public** repo.
5. **Cap and file** — file at most `max_issues_per_session` **new** issues in this run (local and plugin combined), ranked by impact. Only successfully filed issues count: duplicate comments, scan-aborted drafts, drafts printed by the fallback and drafts the user declined do not consume a slot. Drafts beyond the cap are printed (scanned) instead of filed.
   - **Local** — one issue per coherent change in this repo, label `local_label`, using `work-item.yml` headings (target file under `.sdlc/` or `<specs>/`, minimal edit, ACs). They go through `pm` → `implement`; `.sdlc/` edits follow the rules below and are applied by `setup` in **update mode**, never committed directly.
   - **Plugin** — draft to match `templates/github/ISSUE_TEMPLATE/plugin-feedback.yml` with sections **Kind** (`gap` | `bug` | `improvement`), **Affected** (skill, agent or template, or `unsure`), **Version** (from the plugin manifest), **Problem**, **Evidence**, **Proposed change** (optional) and a generic one-line title; file with `gh issue create --repo <plugin_repo> --label <plugin_label>`.
   - **Mode** — `ask` (default): show each scanned draft and file only after the user confirms. `auto` (opt-in): file directly after a clean scan. Never construct or hand out a prefilled issue URL.
   - **Fallback** — if `gh` is unauthenticated, the token cannot be minted, the dedupe search, `gh issue create` or a comment fails (then print the drafts and file nothing), for local and plugin items alike, print the scanned draft in full (title and body) for the user to file by hand and say why. No retry loop.
   See [capture.md](capture.md) for the producer-side friction check that creates these suggestions.
6. **Report** — one short list: issues filed (links), duplicates commented, drafts printed (cap, fallback, declined or aborted scan) and items dropped, with reasons.

## Evolution rules for `.sdlc/` edits
- Edit **in place** and minimally; never delete an existing fact without human confirmation.
- Mark each change `<!-- Updated: YYYY-MM-DD — reason -->`.
- Respect hot/cold: keep `.sdlc/` files small; push detail to `<specs>/` or a cold file.
- Never edit plugin skills, agents or templates from a consuming repo — that is what `plugin-feedback` issues are for.

## Rules
- You never write application code, never commit or push, never edit plugin files.
- Every issue ends with `<sub>` `` `role: improver` · `tool: <tool>` · `model: <model>` `` `</sub>` (exact model that ran, else family + `unknown`).
- Silence is valid: if nothing structural changed and no plugin gap appeared, report "nothing to improve" and stop.
