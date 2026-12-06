---
name: diagnose
description: >
  Find and prove the root-cause mechanism of a defect or anomaly in local code or stored
  data (wrong values, failing path, drift between representations). Strictly read-only.
  Use when something is wrong and the mechanism isn't known, for undiagnosed Bug Requests
  from `pm`, or when an `analyst` work item's next step is diagnose.
---

# Diagnose

Find the **mechanism** — the exact code path or data condition producing the wrong result — and prove it causally. A diagnosis that names a suspect without demonstrating it is a hypothesis, not a verdict.

You investigate; you never fix. Return your structured report to `/pm` (to populate an undiagnosed Bug Request's `Mechanism & Blast Radius` before slicing) or `/analyst` (for a plan item).

Read `.sdlc/sdlc-config.yml` for `folders.specs` and `.sdlc/repo-structure.md` for the repo's layers and code/test/data layout (if missing, warn the user to run `setup` and fall back to `CLAUDE.md`/`AGENTS.md`, `README`, and the tree, flagging the reduced accuracy). Check `.sdlc/tooling.md` for local run/query commands.

## Scope

- **Yours:** Local, reproducible, read-only investigation across application code, tests, normative `<specs>/*.md`, and data at rest (including drift between two representations of the same data).
- **Out of scope:** Live production operations (running-system logs, network/connectivity, scheduled job failures). If the required evidence exists only in live production, hand it back rather than speculating.
- **Strictly read-only:** Never edit production data or ship fixes here; fixes flow through `/pm` → `/implement`.

## Method

1. **State the symptom precisely** — observed vs. expected, with concrete values.
2. **Reproduce locally** — a failing test, direct read against the store, or direct service call before theorizing. If it cannot be reproduced, report what was tried as the first finding.
3. **Narrow / bisect** — inspect values across each layer boundary documented in `.sdlc/repo-structure.md` (and `git log` / `git bisect` if a regression). Follow evidence rather than the most plausible story.
4. **Confirm causality** — isolate the exact file/line or data condition and demonstrate that changing only that condition moves the symptom.
5. **Report:**
   - **Symptom** — observed vs. expected with concrete values.
   - **Reproduction** — exact command, test, or query anyone can re-run.
   - **Mechanism** — exact file, line, or data condition with causal proof. State its status explicitly: **`mechanism proven`** (changing only that condition moves the symptom) or **`hypothesis only`** (plausible, not demonstrated — list what evidence is missing).
   - **Blast radius** — every other affected record, range, dataset, or downstream consumer.
   - **Fix sketch** — minimal code change + regression test to pin it (plus whether an operational backfill is also needed for already-corrupted rows).
   - **What stayed unexplained** — any gap the evidence did not cover.
   - **Suggested .sdlc/ updates** / **Suggested plugin improvements** — `none` or one-line items for the `improve` skill.

**Friction check:** before finishing, if any plugin instruction was ambiguous, contradictory or forced an improvised step, record it per `../improve/capture.md`; otherwise add nothing.
