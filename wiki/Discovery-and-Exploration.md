# Discovery & Exploration

When an idea is still diffuse, blocked on an external fact, needs hands-on prototyping, or hides an unknown bug mechanism, **adlc** provides an **optional upstream discovery layer**: the **`analyst`** skill coordinating four specialized read-only / throwaway skills — **`brainstorm`**, **`research`**, **`prototype`**, and **`diagnose`**.

> **Optional by design:** Clear small features, operator bugs, security fixes, and routine improvements skip `analyst` completely and go straight to **`pm`**. (`pm` can still invoke `diagnose` directly on an undiagnosed `bug` Request.)

---

## Choosing the Right Skill

| What is missing? | Use | Output |
|---|---|---|
| Scope, goal, or trade-offs are still diffuse | **`brainstorm`** | Confirmed decisions + independent work items with next steps |
| An external fact decides it (library semantics, API behavior, spec, format) | **`research`** | Cited answer from primary sources + impact on scope |
| A state model, data shape, or UI layout can't be settled on paper | **`prototype`** | Verdict + Decision Record + optional `artifacts/` snapshots (code deleted) |
| Something in code or stored data is wrong and the cause is unknown | **`diagnose`** | Local reproduction, causal mechanism, blast radius, and fix sketch |

---

## `analyst` — Optional Initiative Coordinator
- Tracks long-term initiatives via a GitHub **`plan` issue** (`plan.yml`) backed by `<plans>/active/<NN>-<slug>/` (Hot/Cold layout: ≤80-line `0-plan_map.md`, append-only `log.md`, per-item files with 5-line `Current Verdict`, cold `artifacts/`).
- Records settled business/architectural choices in unified immutable **`<decisions>/YYYY-MM-DD-<slug>.md`** (and optional evergreen `<user_docs>/`), then files structured **PM Requests** (`request-<type>.yml` or `bug.yml`) for **`pm`**.
- Runs under `identities.analyst` when configured.

---

## `brainstorm` — Relentless Interactive Interview
- **One question at a time**, always stating a recommended answer first.
- **Looks before asking** across nearby code, `<specs>/`, `<decisions>/`, `<user_docs>/`, and active item files (never scanning `<plans>/archive/` or `artifacts/` blindly).
- Walks every open branch until the idea resolves into a coherent PM Request or independent work items for `analyst`. Writes no files.

---

## `research` — Primary-Source Investigation
- **One sentence, one question** per pass (runs as a background subagent where supported).
- **Primary sources only:** library source/official docs at the pinned version, real store/API samples, actual code/`<specs>/`/git history, or raw spec text. Secondary write-ups are explicitly flagged as secondhand.
- Returns: **Answer**, **Evidence** (URL, file:line, version, or command output), **Impact**, and **What stayed open**.

---

## `prototype` — Throwaway Code + Optional Visual Snapshots
- Runs in a dedicated git worktree (`prototype.worktree_path`, `prototype.branch`) that **never merges** to `default_branch`, using in-memory state or read-only data copies.
- **Two branches:**
  - **Logic Prototype (`LOGIC.md`):** pure-logic module driven by a tiny redrawing interactive terminal app.
  - **UI Prototype (`UI.md`):** 3 structurally different layout variants on an existing route via `?variant=` and a floating switcher bar.
- **What survives:** the verdict (in the plan item), a dated Decision Record in `<decisions>/` (if a design was settled), and **optional visual/interactive snapshots** (`.png`, standalone `.html`/`.js`) saved to `<plans>/active/<NN>-<slug>/artifacts/` for the human record before deleting the code worktree.

---

## `diagnose` — Local Read-Only Root-Cause Analysis
- Strictly **local, reproducible, and read-only** across application code, tests, `<specs>/`, and data at rest (live production ops are out of scope).
- **5 steps:** precise symptom → local reproduction → layer bisection (`.sdlc/repo-structure.md`) → causal proof → structured report (**Symptom**, **Reproduction**, **Mechanism**, **Blast radius**, **Fix sketch** + whether an operational backfill is needed, **What stayed unexplained**).
- Feeds either `pm` (populating an undiagnosed `bug` Request before slicing) or `analyst`.
