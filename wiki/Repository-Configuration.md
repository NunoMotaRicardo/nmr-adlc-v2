# Repository Configuration (`.sdlc/`)

Every repository configured for **adlc** carries a `.sdlc/` folder at its git root (`git rev-parse --show-toplevel`). It is the declarative boundary between **repository structure** and **workflow execution** (skills, agents, CI, or GitHub Apps). Consumers read all repo-specific settings from here and **never guess or fall back across repositories**.

Run **`setup`** to generate or migrate these files interactively. Normative spec and templates: [`docs/sdlc-contract.md`](https://github.com/NunoMotaRicardo/nmr-adlc-v2/blob/main/docs/sdlc-contract.md), [`templates/sdlc/`](https://github.com/NunoMotaRicardo/nmr-adlc-v2/tree/main/templates/sdlc), [`templates/github/`](https://github.com/NunoMotaRicardo/nmr-adlc-v2/tree/main/templates/github).

---

## Files in `.sdlc/` and `.github/`

| File | Required? | Purpose |
|---|---|---|
| `.sdlc/sdlc-config.yml` | **Yes (always)** | Machine-readable contract: `role`, GitHub IDs, `folders`, optional `project_repo`, `identities`, `wiki_sync`, `quality_gates`, and workflow blocks |
| `.sdlc/repos.yml` | **Yes when `role: project`** | Manifest of managed sibling repos (`role: target \| tooling`, optional `kind`) |
| `.sdlc/repo-structure.md` | **Yes** (code/IaC/ops) | Architecture layers, dependency rule, source/test/data paths, entry points *(no Folders table)* |
| `.sdlc/tooling.md` | Recommended | Fresh-worktree dependency setup, run/query commands, env var names (never values) |
| `.sdlc/audit.yml` | Optional | Code and live metrics the `audit` skill measures ([details](#audit-metrics-sdlcaudityml)) |
| `.sdlc/quality-gates.md` | Recommended | CI workflow alignment, SAST location, human merge policy |
| `.github/CODEOWNERS` | Recommended (`target` & `standalone`) | Native GitHub gate blocking autonomous merge on sensitive paths until human approves |
| `.github/workflows/wiki-sync.yml` | Optional | Mirrors `folders.user_docs` to the GitHub Wiki (`auto_sidebar: true` generates `_Sidebar.md`) |
| `.github/ISSUE_TEMPLATE/*.yml` & `pull_request_template.md` | Recommended | Role-specific YAML Issue Forms and uniform PR checklist |

---

## `sdlc-config.yml`

```yaml
# ==============================================================================
# STRUCTURE CORE (workflow-independent)
# ==============================================================================
role: standalone            # standalone | project | target
default_branch: main

github:
  owner: "your-owner"
  repository: "your-repo"
  slug: "your-owner/your-repo"
  # Optional GitHub Project v2 board (omit to skip board moves silently):
  project:
    number: 1
    id: "PVT_..."
    status_field_id: "PVTSSF_..."
    statuses:
      backlog: "<option-id>"
      ready: "<option-id>"
      in_progress: "<option-id>"
      in_review: "<option-id>"     # Coding sub-issue: PR in review | PM Request: Review (blocking)
      waiting: "<option-id>"       # Optional, PM Request (and its mirrored intake children): only time-bounded ops criteria left; non-blocking (unset: label only)
      sign_off: "<option-id>"      # Optional, PM Request (and its mirrored intake children): PM-approved, awaiting human close (unset: label only)
      done: "<option-id>"

# Required when `role: target`; omit for `project` and `standalone`.
# project_repo:
#   slug: "your-owner/your-project"
#   path: "../your-project"

folders:
  plans: "plans"                # Hot/Cold plans (outside user_docs/wiki)
  decisions: "docs/decisions"   # Unified immutable Decision Records
  specs: "specs"                # Modular current-state invariants & contracts
  user_docs: "wiki"             # Evergreen human docs; optionally mirrored to GitHub Wiki

wiki_sync:
  enabled: false
  workflow_path: ".github/workflows/wiki-sync.yml"
  auto_sidebar: true

quality_gates:
  test: "uv run pytest -q"
  lint: "uv run ruff check ."
  format_check: "uv run ruff format --check ."
  type_check: "uv run mypy ."
  security: "uv run pip-audit"   # optional: deterministic scanner CI also runs; `quality_gates: {}` is valid for docs/ops repos

ci:
  provider: github               # github (Actions) | agent (the `ci` agent runs the gates in a container; see Implementation Loop → Agent CI)

# ==============================================================================
# WORKFLOW & IDENTITY BLOCKS
# ==============================================================================

# Optional per-role GitHub App identities (omit to use default `gh` / git user).
# `token_cmd` prints a short-lived installation token to stdout; never commit secrets.
identities:
  analyst:  { git_name: "<prefix>-analyst[bot]",  git_email: "...", token_cmd: "adlc-bot-token analyst" }
  pm:       { git_name: "<prefix>-pm[bot]",       git_email: "...", token_cmd: "adlc-bot-token pm" }
  coder:    { git_name: "<prefix>-coder[bot]",    git_email: "...", token_cmd: "adlc-bot-token coder" }
  tester:   { git_name: "<prefix>-tester[bot]",   git_email: "...", token_cmd: "adlc-bot-token tester" }
  reviewer: { git_name: "<prefix>-reviewer[bot]", git_email: "...", token_cmd: "adlc-bot-token reviewer" }

implement:
  worktree_path: ".worktrees/issue-{issue}"
  branch: "issue-{issue}-{slug}"
  max_changed_loc: 500
  # changed_loc_include: ["src/**", "cli/**"]   # optional; when set only matching paths count, then exclude subtracts
  # changed_loc_exclude: ["package-lock.json", "**/*.snap"]   # optional; gitignore-style globs anchored at the repo root, `**` supported; `wiki/` matches its contents

prototype:
  worktree_path: ".worktrees/prototype-{slug}"
  branch: "prototype-{slug}"

review:
  bots: []                      # e.g. ["Copilot", "coderabbitai[bot]"]
  auto_merge:
    enabled: false              # Requires separate identities.reviewer + branch rules + CODEOWNERS
    merge_method: squash        # squash | merge | rebase
    escalate_labels: ["security", "breaking-change", "needs-human-review"]
```

---

## Audit Metrics (`.sdlc/audit.yml`)

Optional. Declares the code and live metrics `/audit` measures: each command is read-only and prints one number (template `templates/sdlc/audit.yml`; `/audit` proposes a list on its first run). Commands are taken from the default branch and a new or changed one needs your yes. Commit the list, and commit `baseline.json` to the storage repo so the next run can compare with it. Keep secrets and hostnames out of both. `baseline.json` carries command approvals, so protect it like code (`CODEOWNERS` on the report folder of the storage repo). The architecture review (`/audit architecture`) needs no metric list.

A repo that uses another repo's API or data shapes can declare it as a producer. Each audit then reads the contract files at the producer's default branch and reports the uses that do not match. The producer needs its own `.sdlc/sdlc-config.yml` whose `github.slug` equals `slug`. Without the key nothing changes.

```yaml
audit:
  producers:
    - slug: "your-org/producer"
      path: "../producer"        # sibling checkout, from the main checkout
      contracts:                 # files or folders in the producer
        - "api/openapi.yaml"
```

---

## Canonical GitHub Templates (`.github/`)

| Template | `project` | `target` | `standalone` | Purpose |
|---|:---:|:---:|:---:|---|
| `request-<type>.yml` | Yes | — | Yes | PM Request, one form per type (`feature`, `improvement`, `security`, `platform`, `operational`); applies the type label |
| `bug.yml` | Yes | Yes | Yes | Defect (blank `Mechanism` signals `diagnose` first) |
| `plan.yml` | Yes | — | Yes | `analyst` long-term initiative backed by `<plans>/active/` |
| `idea.yml` | Yes | — | Optional | Quick inbox capture for `analyst` |
| `research.yml` | Yes | Yes | Yes | Bounded primary-source investigation |
| `work-item.yml` | — | Yes | Yes | Coding sub-issue sliced by `pm` |
| `operational.yml` | — | Optional | Optional | Live ops / backfill / maintenance with safety & rollback |
| `parent.yml` | — | Optional | Optional | Repo-local grouping container |
| `config.yml` | Yes *(with `contact_links`)* | Yes | Yes | Issue chooser config |
| `pull_request_template.md` | Optional | Yes | Yes | Summary, `Closes #`, `specs/` + `user_docs` checks, quality gates |
| `CODEOWNERS` | Optional | Yes | Yes | Enforces human review on sensitive paths |

---

## Optional Keys Added for Briefs, Areas & Self-Improvement
| Key | Purpose |
|---|---|
| `model_hints.{deep,balanced,fast}` | Map capability tiers to this host's models (ignored if the host can't choose) |
| `areas.{sequence,routing_hints}` + `.sdlc/areas/<area>.md` | Area-aware slicing and per-area standards (see `examples/multi-area/`) |
| `self_improvement.{mode,plugin_repo,local_label,plugin_label}` | Controls the `improve` loop (`ask` default; plugin issues go to a public repo) |
| `self_improvement.intake_labels` | Block list of extra labels `pm` treats as intake, besides `plugin-feedback`: not delivery sub-issues, closed at Sign-Off |
| `identities.improver` | Optional bot identity for `improve` (falls back to `pm`) |
| `implement.require_plan_approval` | `medium` \| `high` \| `never` — needs the `plan-approved` label |
| `implement.max_changed_loc` | Ceiling on changed lines including tests and specs for one slice; `pm` sizes each slice to about 60% of it, leaving headroom for `tester` and `reviewer` commits |
| `implement.changed_loc_exclude` | Optional path globs not counted toward `max_changed_loc`; when absent every changed file counts, including tests and specs. `implement` and `reviewer` both use this definition. Only this key is read: counting rules written as comments or prose are ignored, and `reviewer` prints the counted figure and the globs applied in every size escalation |
| `implement.changed_loc_include` | Optional path globs; when set only matching paths count toward `max_changed_loc`, then `changed_loc_exclude` subtracts from that set. When absent every path is a candidate. Used by `implement` and `reviewer` |
| `implement.on_red_base` | `stop` (default) \| `flag`: what `implement` does when the base branch's CI is red; with `ci.provider: github`, a head with no CI is checked with the local quality gates; pending or unknown always asks |
| `review.documentation_standard` | `lean` (default); runtime interface contracts (MCP tool descriptions, CLI help) are exempt |
| `folders.decisions_archive` | Block list of folders with older accepted decision records, kept in place: read-only, read by the architecture review of `/audit`; default none, valid with `decisions: null`; new records go only to `folders.decisions` |
| `security.report_dir` | Where `/security` saves reports |
| `audit.report_dir` | Where `/audit` saves reports and `baseline.json` (default `docs/audits`; in the `project` repo when there is one) |
| `audit.producers` | List of `slug`, `path` (sibling checkout, from the main checkout) and `contracts`: each `/audit` compares the producer's contract at its default branch with what this repo uses |

Full reference: `docs/sdlc-contract.md`.

Agent frontmatter per host (Claude Code, Copilot CLI, Gemini CLI, Codex, Cursor, Antigravity) and the `GH_TOKEN` lint for `agents/*.md`: [`Agent Frontmatter by Host`](https://github.com/NunoMotaRicardo/nmr-adlc-v2/blob/main/docs/sdlc-contract.md#agent-frontmatter-by-host).
