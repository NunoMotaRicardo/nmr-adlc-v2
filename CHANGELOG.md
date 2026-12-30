# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.25.0] - 2026-12-30

### Changed
- Coder and tester run measurements and real-data workloads one at a time under a hard memory limit with swap disabled. They report a memory kill without retrying (#300).

### Fixed
- CI resolves configuration and token commands from the target repository root supplied in the brief (#301).
- Each agent creates its own scratch directory so parallel runs cannot overwrite one another's temporary scripts (#302).

## [0.24.0] - 2026-12-27

### Changed
- An interrupted coding run can be resumed: `coder` commits locally after each green increment and continues from earlier commits and uncommitted changes; `implement` reuses the issue's existing worktree or branch in every mode; batch mode allows several commits per issue and records each boundary SHA (#297).

## [0.23.0] - 2026-12-24

### Changed
- An inline Warning now states that it holds auto-merge: after an approval that leaves Warning threads open, `implement` runs the PR feedback loop and reviews again instead of escalating (feedback #290).
- `tester` treats every behaviour the issue states as expected, takes expected values from the issue or specs, and reports new tests that contradict them (feedback #291).

### Fixed
- `pm` re-reads the Request before posting an audit outcome, so concurrent acceptance audits are less likely to post twice or file duplicate children (feedback #292).

## [0.22.0] - 2026-12-24

### Changed
- Slicing checks its assumptions earlier: `pm` also searches tests affected by a changed entry structure or an added or removed set member, confirms read-only that the data named by criteria exists, and requires a read-only run on the affected data for rules inferred from a sample; `tester` challenges such a rule and `reviewer` warns when the run's evidence is missing (feedback #279, #280, #281).
- `tester` follows a test placement or retention rule stated in the repo's `.sdlc/` files when it writes and commits tests; without one it behaves as before, and a real defect is still reported as `DEFECT FOUND` (feedback #282, #284).

## [0.21.0] - 2026-12-23

### Added
- `pm` documents how to deliver a filed coding issue that has no parent Request: gate, `implement`, no audit, then `improve` (feedback #273, #276).
- `ci-setup` offers to bake dependency and build caches into the CI image and lists the rules for doing it (feedback #274, #276).

### Changed
- Agent CI runs at most one step container at a time per host: the new `scripts/adlc-ci-lock` holds a `flock` around each container. Waiting does not count against `timeout_minutes`, a killed run releases the lock, and a queued run no longer looks like a stale `pending`.
- `implement`: with `ci.provider: github` and no CI on the base head, it runs the local quality gates on that commit and asks only when they cannot run (feedback #269, #276).
- `coder` and `implement` build the PR body from the target repo's pull request template, and `reviewer` reports a missing section as Info (feedback #270, #276).

### Fixed
- Agent CI `timeout_minutes` now stops a step at the limit: step containers run with `--init`, and `timeout -k 30s` kills the client if TERM has no effect. Podman hosts need `catatonit`, which `adlc-ci-engine verify` checks (feedback #272, #276).

## [0.20.0] - 2026-12-23

### Added
- `audit`: from a `role: project` repo with no repo named, it lists the targets and asks which repo to measure, and always names the measured repo first (feedback #261, #266).
- `setup` checks the `audit` report folder against the storage repo's structure rules and offers a CODEOWNERS entry for it; `audit` reports both problems before saving (feedback #262, #266).
- New optional key `folders.decisions_archive`: older accepted decision records that the architecture review also reads (feedback #263, #266).
- New optional key `audit.producers`: each audit compares a producer's contract at its default branch with what the repo uses and reports mismatches (feedback #264, #266).

## [0.19.0] - 2026-12-22

### Security
- `read-default-config.sh` no longer needs `grep -P` for its hidden-character check. Where `grep` lacks it (stock macOS/BSD) the check accepted files with control, bidi, line-break or format characters; it now rejects them there too, and any tool error in the check rejects the file (#258).
- `check-push-recipe.sh` fails when `grep` cannot list the files to check, instead of passing (#258).

### Added
- `read-default-config.sh audit-manifest` prints the default branch's commit SHA and its `.sdlc/audit.yml`, never the working-tree copy; exit 3 means the file is not there (#254).
- `audit` skill: measures the code and live metrics a repo declares in `.sdlc/audit.yml` (new template), compares each run with the last one and a fixed reference in `baseline.json`, reports findings and hands the ones you pick to `pm`; new or changed commands need approval; new key `audit.report_dir` (default `docs/audits`) (#255, #198).
- `audit` reviews code architecture, most-changed code first, using only git: layer breaches, cycles, mixed or pass-through modules, scattered or duplicated concepts, leaky or missing boundaries and hidden coupling; `/audit architecture [path or area]` runs it alone (#256, #198).

## [0.18.0] - 2026-12-22

### Added
- `setup` offers to add a missing `waiting` or `sign_off` board status through the API, keeping existing option IDs and verifying every item's status; the contract no longer requires the GitHub UI and marks both keys optional with label parity (#234).
- Private `project` feeding a public `target`: `setup` flags it and offers to record the rule, `pm` writes sub-issues in fresh words (links allowed, no quotes or copies), and the target issue forms use spec references as placeholders (#235).
- Acceptance audit outcome *Owner action needed* (merged and verified, but a deployment, secret or configuration is pending): `Review` with a `Blocked-on: owner action` line and one operational sub-issue per action (#238, #243).

### Changed
- Linked intake children follow their Request's board status (#233).
- `pm` maps every enumerated Request item to a sub-issue before filing, and treats a missing-data criterion without stale-data behaviour as ambiguous (#244).
- `reviewer` checks an already-enabled auto-merge before every `APPROVE`: another identity's wrong method or a fired trigger gets `COMMENT` and `ESCALATED`; its own is disabled first (#236).
- `coder` lists every caller of a writing method for shared mutable state and guards the load-to-save span or justifies why callers cannot overlap; `reviewer` checks it (#237).
- `adlc-base-ci-state` refuses a slug that differs from the configured `github.slug` and is documented as run from inside the target repo's checkout (#239).
- `ci` uses the literal `mktemp` path in later calls and deletes only that path (#240).
- `ci` and the contract forbid printing the environment or token command output (#241).
- Git identity is set only with per-command `GIT_AUTHOR_*` / `GIT_COMMITTER_*`, and both author and committer are checked after each commit (#242).

## [0.17.0] - 2026-12-21

### Changed
- Contract states the glob syntax for `implement.changed_loc_exclude` (gitignore-style, repo-root anchored, `**` supported, bare directory matches its contents) with directory, recursive and exact-file examples (#230).
- New optional `implement.changed_loc_include` (path globs): when set only matching paths count toward `max_changed_loc`, then `changed_loc_exclude` subtracts; read by `implement` and `reviewer`; unset keeps current behaviour (#229).

## [0.16.0] - 2026-12-21

### Changed
- `reviewer` decides the Code Owner gate mechanically (`reviewDecision`, `mergeStateStatus`, CODEOWNERS match with matched paths listed; `REVIEW_REQUIRED` with auto-merge set returns `ESCALATED`) and prints the counted figure and exclusion globs in size escalations; docs state that only `implement.changed_loc_exclude` is read (#216, #217).
- `ci` treats a `pending` status with no running CI container as stale and overwrites it, documents recovery, and posts a final `error` status when a run is killed (#221).
- Operational form gains `Waiting-until` (`YYYY-MM-DD`, `event: <text>` or `n/a`) and `Check` fields; the fallback body used when a repo has no operational form carries Criterion, Target Scope, Safety, Verification, Waiting-until and Check with no forced Kind, and the Waiting queue sorts dates and lists event-based items as needs manual check (#215, #219).
- `pm` re-audit rebuilds unmet criteria from unticked boxes and posts a fresh Acceptance Report when a Waiting Request has none (#220); a later explicit chat go/pause overrides the Request's pause box and the report says which applied (#218).
- `pm` strategy choice prefers sequential single PRs over `stacked` when a child edits files the parent touched or the parent gained fix-up commits; `stacked.md` gains a post-squash conflict recovery note (#222).
- `improve` adds each filed local issue to the `github.project` board in Backlog, reads it back and reports misses or a skipped placement (#223).

## [0.15.0] - 2026-12-21

### Added
- `pm` Waiting branch files one native waiting-check sub-issue per unmet time-bounded criterion (`operational.yml`, or `work-item.yml` with the `operational` label), carrying `Waiting-until` and `Check`; the Waiting queue lists and dates them, closing one with evidence prompts re-auditing the parent, and they are excluded from the all-sub-issues-done check (#212).

## [0.14.0] - 2026-12-19

### Added
- `self_improvement.intake_labels` (optional block list; `plugin-feedback` is always included): `pm` intake, slicing and the acceptance audit treat an issue carrying any listed label as intake (#206).
### Removed
- `self_improvement.max_issues_per_session`: `improve` no longer caps the number of issues filed per run (the 3-per-run duplicate-comment cap stays).

## [0.13.0] - 2026-12-19

### Added
- `scripts/check-push-recipe.sh` (run by `scripts/check-versions.sh`, with fixture tests) rejects a role-bot push recipe in `agents/`, `skills/` or `docs/` that does not reset the credential helper list first.
- `coder` reports a mandatory `Scope drift` line (report and PR body) that `tester` and `reviewer` read first.

### Changed
- The role-bot push recipe now passes `-c credential.helper=` before the `gh` helper, so an ambient helper can no longer answer instead of the role token.
- `pm` slicing checks the Request's native sub-issues and open child PRs before filing, and reuses them or stops and reports; operational slicing falls back to the `work-item.yml` headings when the repo has no `operational.yml` form.
- `coder` and `reviewer` never check out a branch or PR head in the main checkout.
- `ci` keeps failing step logs outside its work directory before cleanup and reports where.

## [0.12.0] - 2026-12-16

### Added
- `read-default-config.sh git-identity <role>` prints a role's `git_name` and `git_email` (two lines) from the default-branch config, matched on the exact role key, and fails closed on a missing, duplicated or unsafe value (#192).

### Changed
- `coder`, `tester`, `analyst` and the contract take both identity fields from that helper, and the post-commit check now compares name and email (`git log -1 --format='%an <%ae>'`) (#192).

## [0.11.0] - 2026-12-13

### Added
- New optional `implement.changed_loc_exclude` config key (path globs not counted toward `implement.max_changed_loc`). `reviewer` and the `implement` escalation check now count changed lines with the repo's own definition; the default (including tests and specs) applies only when the key is absent (#178).

### Changed
- `implement` step 1b now triggers one baseline `ci` run (new `/ci baseline` input; status only, no PR comment) when `ci.provider: agent` and the default-branch head reads `none`, re-reads the state, and asks the user only if it is still not `pass`; `github` behaviour is unchanged. `implement`, `pm` and `agents/pm.md` board-move guidance now point to the *Personal Projects v2 fallback* in the contract (#187). Baseline `ci` runs re-check the fetched tip against the `ls-remote` SHA and stop on mismatch; the `baseline` keyword wins over a same-named local branch (#187).
- Role-bot permissions: `pm` and `reviewer` now hold read-only `Commit statuses: Read` and `Checks: Read` (documented in the wiki, contract, `setup` verify probes and `ci-setup` preflight with 403 = missing), so the acceptance audit can verify per-PR CI and `implement` may run the base CI check with `--role pm`. `ci` stays least-privilege (`Commit statuses: R/W`, `Pull requests: R/W`): a default-branch baseline run posts only the commit status and skips the PR comment (#186).
- `implement` cleanup now ends each worktree removal with a main-checkout check (on its branch, not detached, clean, worktree gone): it restores the branch only when no uncommitted work is at risk, otherwise reports, and never discards changes; batch, parallel and stacked cleanup refer to it (#184).
- New shared *Reading `gh` Output* note in `docs/sdlc-contract.md` (use `--json` with `-q`, never parse by line position); `coder` and the `implement` mode companions now read the PR URL back with `gh pr view <branch> --json url -q .url` instead of taking the first line of `gh pr create` output (#183).
- Slicing now audits existing tests that a behaviour-reversing Request invalidates and lists them in `Scope` as "tests to rewrite"; the brief contract and `coder` state that all other existing tests pass unchanged, and an unlisted contradicting test is `MISSING_SCOPE` (#182).
- `ci` agent now writes and confirms all step scripts in one tool batch and starts the container only in a later batch, removing a write/start race (#180).
- `tester` now looks up its git identity by exact role key (single value for `git_name` and `git_email`) and checks `git log -1 --format=%an` after each commit, stopping on a mismatch with the configured `git_name` (#179).
- Wiki: documented `implement.changed_loc_exclude` in Repository Configuration and the PR review escalation trigger (#178).

## [0.10.0] - 2026-12-13

### Added
- New non-blocking `waiting` board state (`status:waiting`, optional `github.project.statuses.waiting`) for Requests that are merged and verified except for time-bounded ops criteria: `pm` posts an Acceptance Report with `Waiting-until: <date or event> · check: <what to read back>`, `verify.md` treats `waiting` like `sign_off` for dependents, adds a **Waiting** queue flagging items due for re-audit, `setup` checks the Status option, and the feature/bug issue forms gain an optional "Time-bounded criteria (date or event)" field (#172). `Depends On` satisfaction is stated once in `docs/sdlc-contract.md` (*Board States*) and referenced from `verify.md`, `slice.md` and `implement`.

## [0.9.0] - 2026-12-10

### Changed
- Brief Contract adds `Plugin root` (`<plugin>`, passed by orchestrator skills `implement`, `pr-review`, `ci`, `ci-setup`, `pm`, and `improve` from `<this skill's directory>/../..`, with `$CLAUDE_PLUGIN_ROOT` fallback), replacing `<this agent's directory>/../scripts/...` across all 6 `agents/*.md`.
- Consolidated repeated bot-auth, wrapper (`ngh`), per-command `git -c` / `GH_TOKEN=`, read-back, personal Projects v2 fallback, and attribution rules into `docs/sdlc-contract.md` (*Bot Auth & Attribution*), and decluttered duplicated auth boilerplate, contract prose, and repeated tables across all 6 `agents/*.md` and `skills/{implement,pr-review,ci,ci-setup,pm,analyst,improve,setup}/SKILL.md`.
- **Behaviour change:** agent CI now uses Podman by default (`ci.engine: podman`). Repos that rely on the old default must set `ci.engine: docker`. `ci-setup` checks Podman unless Docker is configured or asked for, and docs use fully qualified image names.
- `ci` agent hardening: fetches the real remote default branch into the CI clone's `refs/remotes/origin/<default_branch>` for both PR and local-ref runs; omits `--network` whenever network is allowed (Podman-safe) and passes `--network none` when offline; waits for backgrounded long steps before reading exit status/logs; and makes `$work` writable (`chmod -R u+w`) before cleanup so read-only language caches do not block removal.
- `ci-setup` step 4 probes image tools one per iteration in a POSIX `for` loop (exiting non-zero if any tool is missing), and `wiki/Agent-CI.md` documents worker/thread caps under `--pids-limit 2048` and where network-needing gates (such as dependency audits) belong.
- Fast-local / full-in-CI gate split is now the default for `coder` and `tester` across both `github` and `agent` CI: when CI runs the full gates, `coder` runs new/affected unit tests plus fast static checks (or the area's *Build and validate* command) and `tester` runs its new adversarial + affected tests plus fast checks on touched test files; both fall back to running every configured `quality_gates.*` command locally when no CI runs, and honor overrides in `.sdlc/quality-gates.md` (documented in `templates/sdlc/quality-gates.md`, `skills/implement/SKILL.md`, `skills/implement/batch.md`, and `docs/sdlc-contract.md`).
- `implement` step 1b runs `adlc-base-ci-state <default_branch> <slug>` without `--role pm` (using default `gh` auth, or `--role reviewer` when configured, avoiding 403 on commit statuses), and `setup` Bot identities verification probes `commits/<default_branch>/statuses?per_page=1` for `reviewer` alongside `actions/runs` and `check-runs`.
- `scripts/adlc-base-ci-state` adds a fail-safe merged-PR tree-SHA fallback under `ci.provider: agent` (reusing a merged PR head's status only when `merge_commit_sha` and `commit.tree.sha` both match `<ref>`), resolving and validating `csha`/`ctree` before querying `commits/$csha/pulls` (with slash-branch fixture coverage), and `scripts/read-default-config.sh` emits a stderr `NOTE:` and returns the origin copy on working-tree `identities`/`self_improvement` drift instead of stopping (still stopping on `github` block drift or working-tree-only roles); `docs/sdlc-contract.md` updated to match.
- Generalized the read-only plugin-agent delegation fallback in `docs/sdlc-contract.md` (*Agent Frontmatter by Host*) and referenced it from `skills/{implement,pm,pr-review,improve}/SKILL.md` (trimming `ci`-only duplication in `implement`); synced `wiki/{Implementation-Loop,Workflow-Overview,Skills-Reference}.md` with the fast-local / full-in-CI default gate split.

## [0.8.0] - 2026-12-09

### Added
- Agent frontmatter host table (contract section *Agent Frontmatter by Host*: Claude Code, Copilot CLI, Gemini CLI, Codex, Cursor, Antigravity; `tools` syntax and fields, checked against host docs on 2026-12-09; the Copilot CLI and Cursor rows are marked `unverified`) and `scripts/check-agent-tokens.sh` (with fixture test `scripts/test-check-agent-tokens.sh`, both run by `scripts/check-versions.sh`): fails with file and line when an `agents/*.md` `gh` command lacks a per-command `GH_TOKEN=` prefix or `GH_TOKEN` is exported. Existing agent files were fixed to pass. Known limitations (also in the contract): separators inside quoted strings, code spans across lines, and a token set on an earlier line are not understood.
- `pm` criteria rules: a criterion citing a limit states the value or the document that does; a criterion about an existing test, guard or linter claims only what it inspects. A Request failing either rule is ambiguous and is raised on the Request before slicing.
- `implement.on_red_base` (`stop` default | `flag`): `implement` reads the base branch head's CI state before briefing agents (new step 1b, per `ci.provider`). Red stops until the user says go, or continues with the failures in every brief under `flag`; missing or pending is unknown and asks the user whatever the setting.
- Optional stacked-PR mode (`skills/implement/stacked.md`): a dependent chain in one repo, one PR per issue, each based on its parent's branch. Merge-based (no rebase, no force-push); parent merges first, then the child is retargeted to the default branch with the default branch merged in, so `Closes #N` takes effect; squash merges are handled by `coder` reviewing that merge; each PR has its own `tester`, `ci` and `reviewer` run against its own diff (the parent branch is the diff base on every round, not only round 1), and approval after retarget is an Integration-Only Re-Approval (`reviewer` accepts `stacked_parent_sha`; it never merges a PR whose base is not the default branch). Parent changes after children exist merge into the child, and unresolvable cases escalate. Listed in the `implement` modes table, `pm` slice §3 and `agents/pm.md` (optional, never for independent-but-overlapping slices, which are batched) and in the new contract section *Execution Modes*.
- Overlap-aware strategy choice: `pm` (`slice.md` §3, `agents/pm.md`) compares each sub-issue's `Scope` files before choosing fan-out; a shared non-append-only file means `batch` in one repo or waves, and XS/S same-repo docs slices on the same files default to `batch`. `implement` `parallel.md` §0 applies the same rule.
- Changelog merge strategy: this repo commits `.gitattributes` with `CHANGELOG.md merge=union`; the contract (*Changelog Merge Strategy*) and `parallel.md` §3 recommend it for consuming repos and state its limits (no fix for duplicates, order or blank-line artefacts; `coder` still reviews the merged `[Unreleased]` list).
- `scripts/adlc-base-ci-state [--role <role>] <branch-or-sha> <owner/repo>`: one helper that reads the CI state of a commit for both `ci.provider` values and prints `pass`, `fail`, `pending` or `none` (per-command `GH_TOKEN`, usage errors exit non-zero); fixture test `scripts/test-adlc-base-ci-state.sh` (stubbed `gh`) runs from `scripts/check-versions.sh`.

### Changed
- `implement` step 1b and the `reviewer` CI state check call `scripts/adlc-base-ci-state` and map its four results to their existing behaviour (`on_red_base`, `CI_MISSING`, unknown asks the user) instead of each describing the per-provider procedure; the contract and wiki name the helper.
- `coder`, `tester` and `reviewer` state that the role token is set in the same tool call as each `gh` / `git push` (every call starts a fresh shell), and that the first comment, review or commit author is read back before continuing; the contract carries the same sentence.
- `coder` confirms a gate that already fails on the base fails identically there, reports it separately and does not fix it inside the issue; `implement` passes known base failures into `coder`, `tester` and `reviewer` briefs, and `tester` and `reviewer` treat them as external (still verifying they are identical on the PR).
- `ci` agent: the ci `GH_TOKEN` is set per `gh` command and never exported, so `git fetch` uses local git credentials; declares its shell tool (`tools: [Bash]`) in frontmatter; `ci` skill and `implement` step 4b document the inline / command-capable-subagent fallback when plugin agents load read-only.
- `coder` searches the specs folder (or the repo's documented contract files when `folders.specs` is `null`) for every public constant, enum value or job/phase name it adds or renames before opening the PR, and updates each hit or lists it as checked in the PR body; `implement`'s coder step includes it.
- One size rule everywhere: `implement.max_changed_loc` counts changed lines including tests and specs (slice, `pm`, `implement`, `reviewer`, config template, contract, work-item Size). `pm` sizes each slice to about 60% of it, leaving headroom for `tester` and `reviewer` commits; XS/S/M stay absolute bands.
- `coder` Gates & Hand-Off is a list of labelled bullets (Gates, Contract-name search, Commit, Gate already red on the base, Report, Handoff notes, Suggested updates) in the same order and with the same rules, so sibling PRs no longer collide on step numbers; no step-number cross-references remain.
- Size wording drift guard: `scripts/check-wording.sh` (run by `scripts/check-versions.sh`, with fixture test `scripts/test-check-wording.sh`) fails (case-insensitive, whitespace- and line-wrap-tolerant) on the stale phrase "(tests included)" and on a missing "including tests and specs" in the files that state the size rule. The config comment and the `Workflow-Overview` and `Planning-and-PM` wiki pages now use the canonical wording and state the 60% headroom; the wiki also covers `implement.max_changed_loc` and `on_red_base`.
- Stacked mode (`stacked.md` §4) records `stacked_parent_sha` in a pre-merge step and keeps the retarget, merge-in and re-approval in a separate post-merge list. The stacked-aware `last_reviewed_sha` range is defined once, in `agents/reviewer.md` Inputs; `stacked.md`, the Integration-Only Re-Approval and `implement` step 5 refer to it. `coder`, `implement` `batch.md` / `parallel.md` and `stacked.md` take only the first line of `gh pr create` output as the PR URL.
- `setup` and the docs recommend one Board view (slice panel by Labels, group by Parent issue, optional filter excluding Done) instead of a table of per-label views; contract section renamed *Type Labels & Board View*. Label creation and meanings are unchanged.

## [0.7.2] - 2026-12-08

### Changed
- `implement` step 5 nests the reviewer-result bullets (`ESCALATED` without a review, `CI_MISSING`, `CI_RERUN`, `CI_RERUN_NEEDED`) under their lead-in line; formatting only, no rule changes.

## [0.7.1] - 2026-12-08

### Added
- Plugin-feedback lifecycle (contract section *Plugin-Feedback Intake*): a `plugin-feedback` issue is intake, never sliced; `pm` triages it behind the Untrusted Issue Gate, implements it through a new or open Request (in its own words) and links each one as a native sub-issue of that Request, or declines it with a reason. The Acceptance Audit ignores these children when checking sub-issues are done, and at Sign-Off `pm` comments on and closes each one the shipped change covers. Board view *Plugin feedback* (`label:plugin-feedback`).

### Changed
- `reviewer` posts Info findings in the review body only; inline comments are for Critical and Warning, since every inline thread blocks auto-merge until resolved.
- `reviewer` submits reviews with the full 40-character head SHA (a short SHA returns 422) and has an *Integration-Only Re-Approval*: when the only commits since approval merge the default branch in, it compares the PR's own change before and after, reviews only the conflict hunks, approves again and re-enables auto-merge, without using a review round. `implement` and `pr-feedback` route this case to it; `parallel` mode checks sibling PRs for conflicts after each merge and no longer needs to serialize issues that only append to the same file.
- `reviewer` re-runs, once, a failed GitHub CI job unrelated to the diff and returns `CI_RERUN`; without the new optional `Actions: R/W` reviewer permission it returns `CI_RERUN_NEEDED` so `implement` asks the user; still red after a re-run escalates. Documented in the setup permissions table and `setup`'s verify step.
- Contract section *Reviewer Results*: one table of what `reviewer` returns (`APPROVE`, `REQUEST_CHANGES`, `COMMENT`, `MERGED`, `AUTO_MERGE_ENABLED`, `ESCALATED`, `CI_MISSING`, `CI_RERUN`, `CI_RERUN_NEEDED`) and how `implement` and `pr-review` handle each.
- `analyst` links each filed Request as a native sub-issue of its `plan` issue; `pm` adds the link at intake when it is missing (*Plan Parent Check*).

## [0.7.0] - 2026-12-07

### Added
- Agent CI: `ci.provider: github | agent` in `sdlc-config.yml` (default `github`, unchanged behaviour). With `agent`, the new `ci` agent (`agents/ci.md`) and `ci` skill (`/ci <PR>`) run `ci.setup` and `ci.steps` (`gate:` or `run:`, default all `quality_gates`) in a throwaway Docker/Podman container (mapped to the host user, `--cap-drop ALL`, no engine socket, steps offline unless `network: on`, per-command timeout) on a fresh clone of the PR head SHA, and post a commit status (`ci.status_context`, default `adlc/ci`) plus a results comment under optional `identities.ci` (falls back to `tester`). `ci.*` and `quality_gates.*` are read from the default branch only. `implement` runs `ci` before `reviewer` and after every push; `reviewer` treats a missing or pending agent status as `CI_MISSING` and accepts only `success` created by the CI identity on the current head; `setup` asks for the provider, image, setup command and steps and offers to make the status a required check. Untrusted PRs run only after the user confirms the SHA.
- `ci-setup` skill and `scripts/adlc-ci-engine` helper. The skill walks the machine and repo through agent CI and is safe to re-run: engine, runtime proof, image (pull and pin, or `ci/Dockerfile` build plus tool probe), `ci` block, a dry run, bot permissions, landing the config, and the required `adlc/ci` check. It does each non-root step after asking and gives the user the exact command for sudo or admin steps. The helper's subcommands are `check`, `verify` (a throwaway container with agent CI's exact flags: ownership and offline checks), `flags` (used by the `ci` agent) and `install` (rootless Podman plus subordinate ID ranges; terminal-only, prints each sudo command and asks first). It runs from the plugin, never from `.sdlc/`. `scripts/test-adlc-ci-engine.sh` (run by `check-versions.sh`) covers each engine mode with stubs. `setup`'s CI provider step hands off to `ci-setup`. A `ci` local-ref run with `config: working-tree` (the `ci-setup` dry run only) reads the working-tree config and posts nothing.
- Dedicated `<prefix>-ci` App documented as the recommended CI identity, with least-privilege permissions (`Commit statuses: R/W`, `Pull requests: R/W`, nothing else; code is fetched with local git credentials), step-by-step creation, the rule that no other role App holds `Commit statuses: write`, and pinning the required `adlc/ci` check to the App as expected source; the tester fallback is documented as weaker.
- Wiki page *Agent CI Setup* (`wiki/Agent-CI.md`): container engine install and verification (rootless Podman or Docker recommended), choosing or building the CI image, the `ci` block, the `ci` App, making `adlc/ci` a required check, a first dry run, and troubleshooting. The `ci` agent picks user flags per engine mode (rootful: host uid; rootless Docker: `--user 0:0`; rootless Podman: `--userns=keep-id`) so checkout files stay owned by the host user.

## [0.6.1] - 2026-12-07

### Changed
- `pm` acceptance audit (`verify.md` 1 and 1a) ticks each verified criterion `- [x]`, leaves unmet or not-yet-observable ones `- [ ]` and names them, re-reads the body before Sign-Off, and the Acceptance Report carries a "Boxes ticked: n/m" line.
- Identity preambles of `pm`, `analyst`, `improve`, `pr-review` (skills) and `pm`, `coder`, `tester`, `reviewer`, `improver` (agents) say to use plain `gh` for role-bot calls and never a generic `gh` wrapper such as `ngh`, which overwrites `GH_TOKEN`; `setup` Bot identities notes the conflict and tells owners to add "role bots win over the generic wrapper wherever identities exist" to user-level instructions.
- `coder` and `tester` set the git identity per command (`git -c user.name=... -c user.email=...` or the `GIT_AUTHOR_*`/`GIT_COMMITTER_*` variables) instead of plain `git config`, which in a linked worktree writes the shared repository config; they also document pushing as the role bot with a per-command credential helper and calling the helper script by its location when its name is not on PATH.
- Installation and Setup permissions table gives the coder `Workflows: R/W`, `Actions: Read` and `Checks: Read` (tester gets the two reads) and notes that permission changes must be accepted on each App installation; `setup` Bot identities verify step probes the CI reads with each role's token (a 403 means missing; on a public repo a 200 proves nothing, so confirm on the App installation page); `implement`'s feasibility gate checks the Workflows permission for slices touching `.github/workflows/`.
- `implement` states that the `implement` skill (main-thread orchestrator) makes board moves, not the `coder`, `tester` or `reviewer` agents, and that Request-level moves belong to `pm`; it lists the transitions (start: in progress, PR opened: in review, merged: done), uses the role bot's token for organization-owned projects and the user's own `gh` session (`gh project` commands only) for user-owned ones, and its final report re-reads board status and fixes any sub-issue that lags.
- `analyst` identity preamble sets the git identity per command (`git -c user.name=... -c user.email=...` on `git commit`, or the `GIT_AUTHOR_*`/`GIT_COMMITTER_*` variables) instead of plain `git config`, which in a linked worktree writes the shared repository config.
- Installation and Setup permissions table gives the tester `Issues: Read` (to read the issue's Acceptance Criteria) and the reviewer `Actions: Read` (to read CI job logs); `setup` Bot identities verify step probes the tester's issue read and the Actions read that covers the reviewer's job logs, alongside the existing CI probes.

## [0.6.0] - 2026-12-07

### Added
- `improve`: worked pre-filing scan example (invented values, one draft before and after, plus the `needs-scan` case) and a closing friction-check line.
- `setup` creates the `accepted` label (all roles; only a maintainer applies it) and, when `plugin-feedback.yml` is installed, the `plugin-feedback`, `gap`, `bug` and `improvement` labels.
- `scripts/read-default-config.sh` and its fixture test (`scripts/test-read-default-config.sh`, run by `check-versions.sh`): reads `.sdlc/sdlc-config.yml` from the default branch only, checks the origin URL against `github.slug`, parses a strict YAML subset, and prints `token_cmd` only when it matches the allowlist `^adlc-bot-token [a-z0-9][a-z0-9_-]*$`. The strict byte rule rejects invalid UTF-8, control characters (tab, CR, C1 including NEL), U+2028/2029, BOM and bidi/format controls, so a comment cannot hide a line; UTF-8 text in comments and untrusted blocks is allowed, while the trusted blocks (`github`, `identities`, `self_improvement`) stay ASCII-only. Roles must match `^[a-z0-9][a-z0-9_-]*$`, and the origin HEAD, fetched commit and remote HEAD must agree and a `url.*.insteadOf` rewrite of origin is refused.
- `improve`: deterministic pre-filing scan rules table with normalisation (NFKC, zero-width removal, percent and base64 decoding), a non-ASCII look-alike rule, abort-versus-redact classes, a rule requiring git context for 32-40 character hex strings, and fixtures.

### Changed
- Untrusted Issue Gate: a `null` `lastEditedAt` means never edited (passes), while an error or unreadable response is undeterminable and fails closed.
- Untrusted Issue Gate: ancestors are read with the parent-link command, and only the "No parent issue found" 404 means no parent; any other error fails closed.
- Untrusted Issue Gate: ancestors in another repo meet the same trust bar (owner and role bots, otherwise `accepted` by that repo's maintainer).
- Untrusted Issue Gate: trusted authors skip only the author check for that issue; ancestors are still checked.
- `implement` points to the gate in every mode (single, parallel, batch) and on PR-feedback runs.
- `improve` and `improver` treat report and comment text as data and read comments only from trusted authors (matched by Bot type plus login on suggestion lines).
- `improve`: duplicate comments always need confirmation and are capped at 3 per run; dedupe trusts a candidate only by `author_association` (OWNER, MEMBER or COLLABORATOR) or a valid `accepted` label under the full gate, so role-bot-authored issues match only via `accepted`.
- `improve`: secret hits abort the draft instead of being redacted; an account pre-check and an author read-back guard filing; local drafts are scanned for home paths.
- Untrusted Issue Gate: the full four-check re-check runs before opening a PR, before pushes on PR-feedback runs, and before filing sub-issues.
- `pm` (skill and agent), `coder`, `tester`, `reviewer`, `analyst`, `pr-review`, `improve` and `improver` read role identities through the default-branch script (`improve` and `improver` via `read-default-config.sh token-cmd <improver|pm>`) and run the printed `token_cmd` directly, not via a shell.
- `setup` warns that `token_cmd` runs as a command.

### Security
- Together these address the main findings of the filing-path security review: config and identities come only from the default branch, `token_cmd` is allowlisted, issue and comment text is untrusted data, scans resist encoding and look-alike evasion, and the gate is re-checked before every write.

## [0.5.0] - 2026-12-06

### Added
- Public plugin-feedback loop: `plugin-feedback.yml` issue form (kind dropdown; maintainer applies the kind label at triage), shared `skills/improve/capture.md` with a one-line friction check in every skill, a pre-filing safety scan (full scan for plugin-bound drafts, secrets-only for local ones), `self_improvement.max_issues_per_session` (default `3`), a print-the-draft fallback, and the `accepted` label gate for non-owner issues. Wiki documents the loop in Skills Reference.

### Changed
- `improve`: plugin drafts follow the form fields, are scanned before filing, `needs-scan` items are never auto-filed, `/improve "<text>"` handles manual lessons, and filing failures print the draft instead of retrying.
- `pm` and `implement` act on non-owner issues only after a maintainer applies `accepted`; otherwise they stop with `status:review`.

## [0.4.0] - 2026-12-06

### Added
- Type labels and board views: `plan`, `feature`, `bug`, `improvement`, `platform`, `security`, `operational` on Requests and `task` on implementation sub-issues, with a recommended filtered view per label (documented in `docs/sdlc-contract.md` and the wiki). `setup` creates the labels idempotently.

### Changed
- The single `request.yml` form is split into `request-feature.yml`, `request-improvement.yml`, `request-security.yml`, `request-platform.yml` and `request-operational.yml` so the type label is applied automatically. Re-run `setup` to refresh `.github/ISSUE_TEMPLATE/` in existing repos.
- `work-item.yml` now labels `task` (was `enhancement`); `operational.yml` adds `task`. `parent.yml` labels are now `epic`, `feature-group`, `task-group`. `pm` labels every sliced sub-issue `task` and every directly filed Request with its type label.

## [0.3.0] - 2026-12-05

### Added
- `setup` configures role bots automatically: installs/refreshes `adlc-bot-token` in `~/.config/adlc-bots/`, repairs its `~/.local/bin` link and permissions, creates missing `<role>.json` files, verifies each role's token and repo access, and writes `identities`. New `setup bots` mode; `setup verify` reports bot drift.

## [0.2.0] - 2026-12-04

### Added
- Capability tiers (`deep`/`balanced`/`fast`) assigned to skills and agents, with optional `model_hints` in `sdlc-config.yml`. No model names are hard-coded; commit trailers and signatures still record the exact model used.
- Brief contract (Goal · Ref · Files in scope · Config · Done-when, references only) for every agent handoff, with stop-on-missing-scope (`MISSING_SCOPE`) in `coder`, `tester`, `reviewer`, and `pm` slicing, plus a token-economy list.
- Completion bar and single consolidated final report in `implement`; "3 failed rounds on the same gate → escalate with evidence" now also covers `tester` fix cycles (previously 2).
- Area-aware structure: optional `.sdlc/areas/<area>.md` (template `templates/sdlc/area.md`), `areas.{sequence,routing_hints}`; `pm` orders sub-issues by area wave and `coder` reads only its area file and respects forbidden zones.
- Self-improvement loop: new `improve` skill and `improver` agent; every agent report ends with `Suggested .sdlc/ updates:` / `Suggested plugin improvements:`; local items become `self-improvement` issues, plugin items become anonymised `plugin-feedback` issues (`self_improvement.*`, optional `identities.improver`). `setup` gains update and verify modes.
- Reviewer severity scale (Critical / Warning / Info) per axis, mandatory Spec axis with a visible `underspecified` Warning when ACs are absent, and an explicit no-PR local review mode.
- Tester: required failure-path coverage, red-then-green discipline, signatures-only handoff notes, `DEFECT FOUND` reporting with tests written/passed/failed.
- `diagnose` reports `mechanism proven` vs `hypothesis only`; `pm` slices bugs only on a proven mechanism.
- Complexity (Low/Medium/High) on work items and `implement.require_plan_approval` with the `plan-approved` label.
- New `security` skill: on-demand read-only OWASP-baseline SAST (`full`/`changes`/`branch`), severity-ranked report under `security.report_dir`; suggested (never required) by `reviewer`/`implement`.
- `review.documentation_standard` (default `lean`) and `examples/multi-area/` worked `.sdlc/` example.
- `operational` Request type: `pm` slices pure live-system actions into `operational.yml` sub-issues (never `implement`) and audits their `Verification` checklist and runbook evidence instead of PR diffs.
- Optional `quality_gates.security` (deterministic scanner/audit command CI also runs), run by `coder`/`tester` and shown in the PR template and `quality-gates.md`; distinct from the on-demand `security` skill.

### Changed
- `setup` installs target issue forms per repo `kind` and trims the PR template to the repo's `folders` and `quality_gates`; an explicit `quality_gates: {}` no longer triggers `MISSING_SCOPE` in `coder`/`tester`.
- Lean docstring standard exempts runtime interface contracts (MCP tool descriptions, CLI help, schema-exported endpoint docs); `reviewer` must not flag them.

## [0.1.0] - 2026-12-02

### Added
- v2 `.sdlc/` repository contract with 3 explicit repo roles (`standalone`, `project`, `target`), bidirectional `repos.yml` ↔ `project_repo` wiring, and 4 orthogonal documentation folders (`plans`, `decisions`, `specs`, `user_docs`) declared in `sdlc-config.yml`.
- Canonical role-specific GitHub Issue Forms (`request.yml`, `bug.yml`, `plan.yml`, `idea.yml`, `research.yml`, `work-item.yml`, `operational.yml`, `parent.yml`, `config.yml`), `pull_request_template.md`, and `CODEOWNERS` under `templates/github/`.
- Optional upstream `analyst` skill managing `plan` issues and Hot/Cold `<plans>/active/` folders (`0-plan_map.md` ≤80 lines, `log.md`, `artifacts/`, `archive/`), unified immutable `<decisions>/`, and structured PM Request handoffs.
- Refocused `pm` delivery control plane (`Review` blocking vs. non-blocking `Sign-Off` states, human-owned Request closure, Post-Delivery Acceptance Audits, parallel-vs-batch execution strategy).
- Dedicated fresh-context agent definitions under `agents/` (`pm.md`, `coder.md`, `tester.md`, `reviewer.md`) supporting tiered pipelines (`XS` vs. `S`/`M`), parallel multi-worktree fan-out, unified two-axis PR review with incremental re-reviews, and autonomous squash-merge under `CODEOWNERS` and escalation guardrails.
- Shared multi-tool 5-role GitHub App identity support (`identities.{analyst,pm,coder,tester,reviewer}`), dependency-free `scripts/adlc-bot-token` helper, and standardized `Tool:`/`Model:` commit trailers + GitHub attribution footers.
- Full multi-agent manifests (Antigravity, Claude Code / Copilot CLI, Codex, Cursor, Gemini CLI), user documentation wiki, and CI validation.

[Unreleased]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.25.0...HEAD
[0.25.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.24.0...v0.25.0
[0.24.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.23.0...v0.24.0
[0.23.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.22.0...v0.23.0
[0.22.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.21.0...v0.22.0
[0.21.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.20.0...v0.21.0
[0.20.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.19.0...v0.20.0
[0.19.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.18.0...v0.19.0
[0.18.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.17.0...v0.18.0
[0.17.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.16.0...v0.17.0
[0.16.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.15.0...v0.16.0
[0.15.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.14.0...v0.15.0
[0.14.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.13.0...v0.14.0
[0.13.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.12.0...v0.13.0
[0.12.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.11.0...v0.12.0
[0.11.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.10.0...v0.11.0
[0.10.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.9.0...v0.10.0
[0.9.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.8.0...v0.9.0
[0.8.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.7.2...v0.8.0
[0.7.2]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.7.1...v0.7.2
[0.7.1]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.7.0...v0.7.1
[0.7.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.6.1...v0.7.0
[0.6.1]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.6.0...v0.6.1
[0.6.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.5.0...v0.6.0
[0.5.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.4.0...v0.5.0
[0.4.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/NunoMotaRicardo/nmr-adlc-v2/releases/tag/v0.1.0
