# Documentation & Specs

**adlc** organizes repository documentation into **four strictly orthogonal folders** declared once in `.sdlc/sdlc-config.yml` under `folders` — optimizing for **low agent session context tokens** and **zero cross-surface duplication** while preserving a complete permanent record for humans.

---

## The Four Folders & Role Defaults

Every path is relative to the repo root (no trailing slash), or `null` when that repo does not carry that folder:

| Key | `standalone` | `project` | `target` (code / IaC) | `target` (ops) | Audience & Cadence |
|---|---|---|---|---|---|
| `plans` | `plans` | `plans` | `null` | `null` | Hot/Cold planning workspace — **detached from `user_docs`/`wiki`** |
| `decisions` | `docs/decisions` | `wiki/decisions` | `null` | `null` | Unified immutable Decision Records — cold by default, read on demand |
| `specs` | `specs` | `null` | `specs` | `null` | Modular current-state invariants & cross-boundary contracts — updated atomically in code PRs |
| `user_docs` | `wiki` | `wiki` | `null` *(or `wiki`)* | `null` | Evergreen human/end-user documentation — optionally mirrored to GitHub Wiki |

### Hot vs. Cold Context Principle
Stored history in git is cheap and valuable for humans; what hurts agent quality and cost is pulling huge historical files into **active session context**. The four-folder contract separates **hot files** (small, strictly current-state, loaded automatically) from **cold files** (complete permanent records read only on demand).

---

## 1. `plans` — Hot/Cold Planning Workspace

Plans always live **outside** `user_docs`/`wiki` so retired plans and non-Markdown prototype artifacts never clutter the published GitHub Wiki or agent coding sessions.

```text
<plans>/
├── active/
│   └── <NN>-<slug>/
│       ├── 0-plan_map.md       # HOT: ≤80 lines (~1.5k tok), live state ONLY (overwritten in-place)
│       ├── log.md              # COLD: append-only dated session journal
│       ├── <N>-<slug>.md       # ON-DEMAND: 5-line Current Verdict header + dated trail
│       └── artifacts/          # COLD (agent-ignored): .png, .html, .js, data samples
└── archive/
    └── <NN>-<slug>/            # COLD (agent-ignored): retired plans moved via git mv
```

- **`0-plan_map.md` is state, never history.** Overwrite rows in place; never append dated retrospective essays or superseded status tables.
- **`artifacts/`** preserves visual screenshots and interactive HTML/JS prototype snapshots permanently for humans without polluting agent searches.
- **Retirement:** when every work item completes, `git mv <plans>/active/<NN>-<slug> <plans>/archive/<NN>-<slug>` keeps 100% of the history in git while keeping `active/` tiny.

---

## 2. `decisions` — Unified Immutable Decision Records

Instead of splitting decisions into parallel Functional Decision Records (FDRs) and Architecture Decision Records (ADRs) that often repeat the same rationale, **adlc** uses **one unified decision stream**:

- One file per decision: `<decisions>/YYYY-MM-DD-<slug>.md` with `Context`, `Evidence / Measurements`, `Decision`, `Consequences`, and optional `Supersedes:`.
- **Immutable once accepted:** never edited in place (only superseded by a newer dated record), so ongoing maintenance cost is zero.
- **Centralized in multi-repo mode:** in `project` + `target` setups, **all decisions live in the `project` repo** (`wiki/decisions/` by default) so there is only one place to look.
- **Older records kept in place:** list their folders in `folders.decisions_archive`. The `/audit` architecture review reads them; new records still go only to `folders.decisions`.

---

## 3. `specs` — Modular Current-State Invariants & Contracts

Lives in the repo that owns the implementation (`target` or `standalone`):

- **One file per narrow domain** (soft ceiling ~150 lines) — never split one domain across separate `*-schema.md` and `*-invariants.md` files, and split large monoliths by surface/domain so an agent touching one area loads only ~2k–3k tokens.
- **Normative rules only:** write-order guarantees, edge-case semantics, layering rules, storage layout invariants, and cross-repo contracts.
- **Zero duplication with code:** do not hand-copy Pydantic/OpenAPI field tables, UI CSS cosmetics, or historical PR numbers into `specs/`.
- **Atomic updates:** updated in the **same PR** as the code change so `specs/` never drifts from reality.

### Boundary with Code & Docstrings
- **Types & schemas** express *what* (fields, endpoints, return shapes).
- **Lean docstrings / inline comments** express *local why* (1-line module purpose + surgical `# why` comments on non-obvious invariants or concurrency subtleties — avoiding ceremonial `Args:`/`Returns:` blocks that merely repeat strict types). Runtime interface contracts — MCP tool/resource/prompt descriptions, CLI help text, schema-exported endpoint docs — are exempt: they are product text and may be fully descriptive.
- **`specs/`** expresses *system-level invariants and cross-boundary contracts*.

---

## 4. `user_docs` — Evergreen Human Documentation

Human-facing guides: install, configure, use, high-level functional concepts, visual diagrams, and system topology.

- Written in **present tense**; links to code-repo `specs/` for low-level rules instead of repeating them.
- **No per-module `architecture/code/` `Current State` essays** — module orientation lives in `CLAUDE.md`, `.sdlc/repo-structure.md`, and the real code tree.
- **GitHub Wiki mirroring (`wiki-sync.yml`):** mirrors `folders.user_docs` (with `rsync --delete`) on every push to `default_branch`. When `wiki_sync.auto_sidebar: true`, CI generates `_Sidebar.md` automatically so agents spend zero tokens maintaining sidebar links.

> **Legacy fallback:** If a repo predates v2 (no `folders` in `sdlc-config.yml`), consumers fall back to the older **Folders** table in `.sdlc/repo-structure.md` and suggest running `setup` to migrate.
