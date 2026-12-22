# Architecture review
Find where the structure makes change expensive. Name the problem and what it costs; do not design a new structure or change code. Everything here needs only git and search, at the audited commit.

## Rank before reading
1. Declared rules come first: `.sdlc/repo-structure.md`, `.sdlc/areas/*.md`, the `folders.specs` files and the accepted records that bear on the top areas of step 5. Take records from `folders.decisions` and `folders.decisions_archive` of the measured repo (at the audited commit) and of the storage repo, when it is another one (at its sha). A superseded or rejected record is not accepted. A listed folder that does not exist goes under *Not measured*.
2. History: `git log <sha> --since=<90 days before its date> -M --no-merges --name-status`. A younger repo: use all of it. State the window and the commit count, and say if the clone is shallow.
3. Count commits per file, moving history to the current name across renames. A rename without edits counts as no change. Drop deleted, binary, generated and vendored files (lockfiles, vendored folders, `linguist-generated` and `linguist-vendored` attributes, "generated" headers), and say what was dropped.
4. Size is the line count from `git grep -I -c '' <sha>`. File score = commits x lines.
5. An area is one declared in `.sdlc/areas/`, else a top-level folder (one level deeper under a single source folder). Rank areas by the sum of their file scores and read the highest-scored files of the top areas first. The first three are **much-changed**; with three areas or fewer, only the first. With a path or area as scope, rank the whole repo, then read and report only what touches the scope.
6. **Hidden coupling:** two files kept in step 3, in different areas (not a test with its subject, neither at the repo root), changed together in at least 3 commits and in half or more of the commits of the less changed one. Leave out commits touching over 30 files.

## Categories
| Category (`arch-<slug>`) | Signal |
|---|---|
| layer breach (`layer`) | An import or call against the declared dependency direction; with none declared, against the usual one (`speculative`) |
| dependency cycle (`cycle`) | Modules that reach each other through imports or references; one finding per shortest loop |
| unrelated reasons to change (`mixed`) | One module whose commits fall into groups with different purposes and companion files |
| pass-through module (`pass-through`) | It mostly forwards: deleting it would only move the complexity, not spread it across callers |
| scattered concept (`scattered`) | One kind of change needs edits in many files |
| duplicated concept (`duplicated`) | The same rule, type or constant defined more than once |
| leaky boundary (`leaky`) | Storage shapes, private names or vendor types used outside their module |
| hidden coupling (`coupling`) | A file pair from step 6 with no declared reason to change together |
| missing boundary (`boundary`) | An external system's client, query or protocol used directly from many places |

A single-implementation interface alone is not a finding.

## Findings
Fingerprints, types and statuses are those of `metrics.md`, with `arch-<slug>` as the check (for several files, the path is the first in sorted order and the subject the second, else the symbol or concept). Each finding names its files, the counts behind it, what it costs in change, tests or understanding, and one strength:
- **strong:** measured, and in a much-changed area.
- **worth exploring:** measured, in a quiet area.
- **speculative:** reasoned only; always `unverified`.

A finding that contradicts an accepted decision is reported only with a measured cost, names the decision and has type `decision`.

Report at most ten, ranked by strength, then cost. For every category without one, say what was checked and how many. Add to the report an `## Architecture` section: window, commit count, ranking, hidden coupling, and the number of files in scope and not read.
A structural count worth following (for example layer breaches) can be proposed as a `code` metric; add it to `.sdlc/audit.yml` only with a yes.
