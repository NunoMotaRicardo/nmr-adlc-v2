# adlc-v2 — Agentic Developer Lifecycle

A tool-neutral plugin implementing a three-layer, multi-identity Agentic Developer Lifecycle (ADLC) for GitHub repositories: **optional upstream discovery** (`analyst`), a **human-facing delivery control plane** (`pm` with `Review` and non-blocking `Waiting` / `Sign-Off`), and an **autonomous delivery loop** (`coder` → `tester` → `reviewer`) backed by separate GitHub App identities and native `.github/CODEOWNERS` guardrails.

```
[optional] analyst (plans · brainstorm · research · prototype · diagnose · decisions)
                            │  files Request
                            ▼
You ◀──▶ pm (Requests: feature · bug · improvement · security · platform) ──▶ Sign-Off (non-blocking)
                            │  slices sub-issues (parallel fan-out / batch)
                            ▼
         implement: coder ─▶ tester ─▶ reviewer (two-axis review · APPROVE & auto-merge)
```

> **Full documentation lives on the [Wiki](https://github.com/NunoMotaRicardo/nmr-adlc-v2/wiki).**

---

## Prerequisites

- **`git`** (with worktree support)
- **[GitHub CLI (`gh`)](https://cli.github.com/)**, authenticated (`gh auth status`)
- **`jq`** (used by the `reviewer` agent to assemble GitHub PR review payloads)
- **Optional — GitHub Project v2 board**: requires `read:project` and `write:project` scopes:
  ```bash
  gh auth refresh -s read:project -s write:project
  ```
- **Optional — Autonomous PR approval & merge**: separate GitHub App identities (`identities.{analyst,pm,coder,tester,reviewer}`), branch protection rulesets, and `.github/CODEOWNERS` (see the **[GitHub Apps & Settings Setup Guide](https://github.com/NunoMotaRicardo/nmr-adlc-v2/wiki/Installation-and-Setup#setting-up-separate-github-apps--autonomous-merge)**).

---

## Install

### Claude Code

```bash
claude plugin marketplace add NunoMotaRicardo/nmr-plugins
claude plugin install adlc-v2@nmr-plugins
```

### Antigravity

```bash
agy plugin install https://github.com/NunoMotaRicardo/nmr-adlc-v2
```

### Gemini CLI

```bash
gemini extensions install https://github.com/NunoMotaRicardo/nmr-adlc-v2
```

### Codex, Copilot CLI, and Cursor

Add the [nmr-plugins](https://github.com/NunoMotaRicardo/nmr-plugins) marketplace in your tool and install `adlc-v2`.

> Ships 14 [Agent Skills](https://agentskills.io/) (`skills/<name>/SKILL.md`) and 6 dedicated agent definitions (`agents/{pm,coder,tester,reviewer,improver,ci}.md`). Primary development targets Claude Code; other tools are supported on a best-effort basis.

---

## Repository Setup

Everything repo-specific lives in the target repository's `.sdlc/` folder — never hardcoded in the skills or agents. Configure each repository once:

1. **Run the `setup` skill** inside your repository (e.g., `/setup` or *"Set up `.sdlc/` configuration for this repository"*):
   - Confirms `default_branch`, GitHub IDs, and repository `role` (`standalone`, `project`, or `target`), wiring `.sdlc/repos.yml` ↔ `project_repo`.
   - Configures the four documentation folders (`plans`, `decisions`, `specs`, `user_docs`) directly in `sdlc-config.yml` (including v1→v2 migration support).
   - Detects your stack and proposes `quality_gates.*` matching CI verbatim plus fresh-worktree setup in `tooling.md`.
   - Configures worktree/branch templates, `max_changed_loc`, optional `identities` (5 GitHub Apps), optional `review.auto_merge`, optional GitHub Project v2 board (with non-blocking `sign_off`), role-specific `.github/ISSUE_TEMPLATE/` forms, `pull_request_template.md`, `.github/CODEOWNERS`, and optional GitHub Wiki mirroring (`wiki-sync.yml` + `auto_sidebar`).
2. **Review and commit the generated files.** `setup` never commits or pushes automatically.
3. **Complete optional GitHub setup** (if enabled):
   - **GitHub Apps & Rulesets:** create the per-role GitHub Apps and configure branch protection + `CODEOWNERS` (step-by-step checklist on the [Installation & Setup](https://github.com/NunoMotaRicardo/nmr-adlc-v2/wiki/Installation-and-Setup) page).
   - **GitHub Project v2:** add `Sign-Off` and (optionally) `Waiting` status options and ensure `gh` has `read:project` + `write:project`.
   - **GitHub Wiki mirroring:** enable Wikis in repo settings and create one initial page manually.
4. **Start working:** send clear features/bugs/improvements directly to **`pm`**, or open a long-term exploration with **`analyst`**.
5. **Measure when you want to:** **`audit`** (`/audit`) measures the code and live metrics declared in `.sdlc/audit.yml`, compares them with the last run and a fixed reference, and hands the findings you pick to `pm`; `/audit architecture` reviews the structure, most-changed code first.

---

## Documentation

Read the full user documentation on the **[nmr-adlc-v2 Wiki](https://github.com/NunoMotaRicardo/nmr-adlc-v2/wiki)**:

- **[Home](https://github.com/NunoMotaRicardo/nmr-adlc-v2/wiki)** — Philosophy, three-layer architecture, and documentation map
- **[Installation & Setup](https://github.com/NunoMotaRicardo/nmr-adlc-v2/wiki/Installation-and-Setup)** — Install steps, `setup` walkthrough, 5 GitHub Apps setup, and GitHub Ruleset / `CODEOWNERS` checklist
- **[Workflow Overview](https://github.com/NunoMotaRicardo/nmr-adlc-v2/wiki/Workflow-Overview)** — Three-layer ADLC flow, `Review` vs. non-blocking `Waiting` / `Sign-Off`, escalation matrix, and ownership
- **[Discovery & Exploration](https://github.com/NunoMotaRicardo/nmr-adlc-v2/wiki/Discovery-and-Exploration)** — Optional upstream `analyst`, `brainstorm`, `research`, `prototype`, and `diagnose`
- **[Planning & PM](https://github.com/NunoMotaRicardo/nmr-adlc-v2/wiki/Planning-and-PM)** — Optional `analyst` plans vs. `pm` Requests, slicing, Acceptance Audits, and `Sign-Off`
- **[Implementation Loop](https://github.com/NunoMotaRicardo/nmr-adlc-v2/wiki/Implementation-Loop)** — Autonomous `coder` → `tester` → `reviewer` pipeline, tiered runs, parallel fan-out, and batch mode
- **[PR Review & Feedback](https://github.com/NunoMotaRicardo/nmr-adlc-v2/wiki/PR-Review-and-Feedback)** — Unified two-axis `reviewer` agent, incremental re-reviews, auto-merge guardrails, and feedback triage
- **[Repository Configuration (`.sdlc/`)](https://github.com/NunoMotaRicardo/nmr-adlc-v2/wiki/Repository-Configuration)** — File-by-file `.sdlc/` schema, `identities`, `auto_merge`, `CODEOWNERS`, and GitHub Issue/PR templates
- **[Documentation & Specs](https://github.com/NunoMotaRicardo/nmr-adlc-v2/wiki/Documentation-and-Specs)** — Hot/Cold `plans`, unified `decisions`, modular `specs`, lean docstrings, and evergreen `user_docs`
- **[Multi-Repo Mode](https://github.com/NunoMotaRicardo/nmr-adlc-v2/wiki/Multi-Repo-Mode)** — `project` + `target` repos (`repos.yml` ↔ `project_repo`) and cross-repo Request routing
- **[Skills & Agents Reference](https://github.com/NunoMotaRicardo/nmr-adlc-v2/wiki/Skills-Reference)** — Cheat sheet for all 14 skills, 6 agents, and 7 optional bot identities

Contributor contract reference: [`docs/sdlc-contract.md`](docs/sdlc-contract.md), [`templates/sdlc/`](templates/sdlc/), and [`templates/github/`](templates/github/).

---

## Contributing

Contributions are welcome — bug reports, ideas, and pull requests, especially for other AI tools and ecosystems. Please open an issue first for anything large.

See [`AGENTS.md`](AGENTS.md) for ground rules: keep skills and agents tool-neutral, keep repo-specific values out of the plugin, and keep `templates/` and `docs/sdlc-contract.md` in sync with config keys.

## License

[MIT](LICENSE)
