# Implementation Loop

The **`implement`** skill is the **autonomous delivery orchestrator**. Given one or more coding sub-issues created by `pm`, it runs isolated git worktrees through **three dedicated fresh-context agents** — **`coder`**, **`tester`**, and **`reviewer`** — each acting under its own GitHub App identity, and auto-merges clean PRs unless an escalation guardrail or `.github/CODEOWNERS` fires.

---

## Single-Issue Autonomous Loop

```mermaid
flowchart TD
    G["1. Feasibility & Dependency Gate\nTier: XS (skip tester) | S/M (full)"] --> W["2. Isolated Git Worktree\nBoard → In Progress"]
    W --> C["3. coder agent (nmr-coder[bot])\nTDD · lean # why · specs/ · user_docs · gates · Open PR"]
    C --> T["4. tester agent (nmr-tester[bot]) [S/M tier]\nAdversarial & edge-case tests · gates · PR Test Report"]
    T -->|DEFECT FOUND| C
    T -->|PASS| R["5. reviewer agent (nmr-reviewer[bot])\nUnified Two-Axis PR Review (incremental rounds 2–3)"]
    R -->|"REQUEST_CHANGES\n(rounds 1–2)"| F["PR Feedback Loop\ncoder fixes + tester verifies + resolve threads"]
    F --> R
    R -->|"Round 3 failing\nor Escalation / CODEOWNERS"| ESC["Stop & Escalate\npm moves parent Request → Review"]
    R -->|"APPROVE + CI green\n+ auto_merge enabled"| M["Auto-Merge (squash)\nRemove worktree → Done"]
    M --> PM["6. All sibling sub-issues closed?\npm Acceptance Audit → Sign-Off"]
```

### Tiered Pipeline (Speed & Token Optimization)
- **`XS` tier (≤100 LOC, chores/docs/trivial fixes):** `coder` → `reviewer` (skips separate `tester` agent spin-up; `coder` runs fast local gates when CI runs full gates, else full gates).
- **`S` / `M` tier (features, bugs, security, behavior changes):** `coder` → `tester` → `reviewer`.
- **Agent CI (`ci.provider: agent`):** `ci` runs before `reviewer` and again after every push, in both tiers. See [Agent CI](#agent-ci-ciprovider-agent).

### The Three Dedicated Agents (`agents/`)
1. **`agents/coder.md` (`identities.coder`):**
   - Installs dependencies per `.sdlc/tooling.md` in the fresh worktree.
   - Implements via red-green TDD through public interfaces.
   - For shared mutable state (or an await between reading and writing it), lists every caller of the writing method and guards the load-to-save span or explains in the PR body why callers cannot overlap; `reviewer` checks it.
   - Writes **lean docstrings** (1-line module purpose + surgical `# why` comments — no ceremonial `Args:`/`Returns:` repeating types).
   - Updates modular **`<specs>/`** (1 file/domain, ≤150 lines) and **`<user_docs>/`** atomically in the same PR.
   - Runs fast local gates when CI runs full gates (or all `quality_gates.*` verbatim when no CI runs, honoring `.sdlc/quality-gates.md`), commits locally after each green increment, pushes, checks off issue tasks, and opens the PR.
   - Declares a one-line `Scope drift` (files changed outside the issue's `Scope`, or `none`) in its report and the PR body; `tester` and `reviewer` read it first.
   - Like `reviewer`, never checks out a branch or PR head in the main checkout (worktree, or fetch and diff only).
2. **`agents/tester.md` (`identities.tester`):**
   - Fresh context: reads **only** Issue ACs + `<specs>/` + PR diff, plus `coder`'s `Scope drift` line and handoff notes (never the coder's reasoning).
   - Writes adversarial boundary, error-path, concurrency, and integration tests trying to break the code.
   - Runs targeted adversarial/affected tests and fast checks when CI runs full gates (or the full `quality_gates.*` suite when no CI runs, honoring `.sdlc/quality-gates.md`), pushes test commits under `identities.tester`, and posts a **Test Verification Report** comment on the PR.
   - Never edits production code — if a spec-backed test fails, reports `DEFECT FOUND` back to `coder`.
3. **`agents/reviewer.md` (`identities.reviewer`):**
   - Replaces both local review and separate `pr-review` with **one unified two-axis review** (**Standards + Spec**) directly on the PR.
   - Uses **incremental re-review** (`last_reviewed_sha..HEAD` + open threads) on rounds 2–3 to save tokens.
   - Submits `REQUEST_CHANGES` or real GitHub **`APPROVE`** (enabled by separate bot identity) and triggers squash auto-merge when `review.auto_merge.enabled: true`, CI is green, all threads are resolved, and zero Escalation Triggers fire.

---

## Agent CI (`ci.provider: agent`)

Set `ci.provider: agent` in `.sdlc/sdlc-config.yml` to replace GitHub-hosted CI with the **`ci` agent** (`agents/ci.md`); the default `github` keeps GitHub Actions. Install and setup steps: **[Agent CI Setup](Agent-CI)**.

- **What runs:** `ci.setup` once (with network), then each of `ci.steps` (`gate: <quality_gates key>` or `run: <command>`; default all gates) in a fresh `ci.image` container on Podman (default) or Docker: host uid, all capabilities dropped, no engine socket, no network for the steps unless `network: on`, a per-command timeout, no secrets.
- **On what:** a fresh local clone of the PR head SHA. The `ci` and `quality_gates` blocks are read from the **default branch**, so a PR cannot change its own CI.
- **Reading the state:** `implement` step 1b (base branch head) and `reviewer` (PR head) both call `scripts/adlc-base-ci-state`, which prints `pass`, `fail`, `pending` or `none` for either `ci.provider`, so neither keeps its own per-provider procedure. It runs inside the target repo's checkout and refuses a slug that differs from that repo's `github.slug`. Under `ci.provider: agent`, a `none` base state (typical right after a squash merge) makes `implement` run one baseline `ci` run on the default branch head, which posts only the commit status; you can run the same thing yourself with `/ci baseline`. `implement` asks you only if the state is still not `pass`.
- **Result:** a commit status (default context `adlc/ci`) plus a PR comment with per-step results and failing log tails. Full logs of failing steps are kept on the CI host (`~/.local/state/adlc-ci/<owner>-<repo>/`, or under `$XDG_STATE_HOME`). Make the context a required status check so GitHub enforces it; `reviewer` refuses to approve or merge without a `success` from the CI identity on the current head SHA.
- **When:** `implement` runs it after the coder/tester pushes and after every fix push. Pushes the agents did not make need `/ci <PR>`.
- **Example:**
  ```yaml
  ci:
    provider: agent
    image: "docker.io/library/python@sha256:<digest>"
    setup: "pip install --user uv && ~/.local/bin/uv sync --extra dev"
    steps:
      - gate: lint
      - gate: test
  ```
- **Why not a self-hosted GitHub runner?** A containerised Actions runner (e.g. the community `myoung34/github-runner` image) keeps GitHub in charge, but GitHub advises against self-hosted runners on public repos, where fork PRs could run code on your host. Agent CI runs only agent-made PRs, or ones you confirm.

## Execution Modes: Parallel Fan-Out vs. Sequential Batch

### Parallel Multi-Worktree Fan-Out (`parallel.md` — Default)
When `pm` slices 2+ **independent** coding sub-issues (no `Depends On` edges and disjoint files/modules), `implement` runs them **concurrently in separate git worktrees** (`.worktrees/issue-A`, `.worktrees/issue-B`), opening separate small, fast-merging PRs:
- Before fan-out the overlap rule applies (`skills/pm/slice.md` §3): issues sharing a non-append-only file are batched (same repo) or run in consecutive waves; append-only overlap (changelog, index) stays parallel.
- Cross-repo independent issues can run in parallel across their respective target repos.
- Failure/escalation in one issue never blocks independent sibling issues.

### Sequential Single-PR Batch (`batch.md` — Chosen by `pm` or User)
When `pm` (or you) decides that tightly coupled sequential sub-issues in the **same repo** review better together, `batch.md` runs them in dependency order inside one shared worktree (one or more commits per issue, `coder` + scoped `tester` and a recorded boundary SHA at each issue, failure preservation on `batch-failed/<batch_branch>/<issue>-<sha>`), opening one combined PR for unified `reviewer` verification.

### Stacked PRs (`stacked.md` — Optional)
For a dependent chain in one repo where separate reviews or rollback per step are wanted, `stacked.md` opens one PR per issue, each based on its parent's branch. Merge-based (no rebase, no force-push); the parent head SHA is recorded before the parent merges, then the child is retargeted to the default branch with it merged in. Each PR gets its own `tester`, `ci` and `reviewer` run against its own diff. Never used for independent-but-overlapping slices (batched instead). Prefer sequential single PRs when a child edits files its parent touched or the parent has fix-up commits (a squash merge can then conflict heavily); the guide has a short recovery note.

---

## Resuming an Interrupted Run
`coder` commits locally after each green increment (it pushes only where it did before), so a stopped run keeps its progress. Run `implement` on the same issue again: it finds the worktree or branch by issue number and reuses it instead of creating a new one, and `coder` inspects the existing commits and uncommitted changes and continues from them. Nothing is discarded to do this. In a batch, each finished issue's boundary SHA is recorded in a local ref (`refs/adlc/landed/<branch>/<issue>`), which tells a resumed run which issues already landed.

---

## Briefs, Gate Loops & Final Report
`implement` hands each agent a **brief of references** (goal, issue/PR refs, files in scope, `.sdlc/` files, done-when) — never pasted contents. Agents return `MISSING_SCOPE` rather than exploring; `coder` escalates to `pm`. Gate loops repeat only the failed gate (and gates whose input changed); **3 failed rounds on the same gate → stop and escalate with evidence**. A sub-issue is delivered only after ACs are verified, gates passed or escalated, and the human receives **one consolidated final report**.

---

## Automatic Post-Merge Handoff
Once a PR merges, `implement` removes the worktree, marks the coding sub-issue `done`, unblocks dependent coding sub-issues, and — once **all sibling sub-issues of the parent PM Request are closed** — immediately invokes `pm` (`verify.md`) to run the **Post-Delivery Acceptance Audit** → **`Sign-Off`** (non-blocking) or **`Review`** (blocking).

---

## Tester Rules & Self-Improvement
- **`tester`** needs a happy path **and** a failure path for every new/changed behaviour, runs each new test red-then-green where feasible, checks assertions can fail, challenges a rule inferred from sampled data (reporting inputs where the rule itself gives an implausible result), may use only the coder's signatures-only `Handoff notes`, and reports `DEFECT FOUND` rather than fixing production code.
- **Complexity gate:** Medium+ slices need `plan-approved` when `implement.require_plan_approval` says so.
- **Self-improvement:** every agent report ends with `Suggested .sdlc/ updates:` and `Suggested plugin improvements:`; `pm` hands them to `improve` after the Acceptance Audit.
