# Metrics, baseline and report

## The list (`.sdlc/audit.yml`)
Fields are in the template. A command is read-only, prints one number and holds no secret, token or hostname (it reads them from the environment). It runs in a POSIX shell from the repo root. A failure must exit non-zero: a pipeline that turns an error into `0` is a wrong metric, so check this before agreeing one. A count of zero must exit 0 (`grep -c` and `git grep` exit 1 on no match).

**Files involved** in an approval: every repo file the command runs or takes instructions from (script, query file, `Makefile`, `package.json`), and the repo files those run or load, including symlink targets. A folder or glob they load from counts as that folder. A file or folder that is only measured is not one.
Hash each with `git rev-parse <sha>:<path>` (a folder gives its tree id). First run: `git hash-object <file>` (a symlink: `git rev-parse HEAD:<link>`); for a folder `git rev-parse HEAD:<folder>`, and with uncommitted or ignored files in it write no `approved`. A script or query file outside the repo cannot be hashed: write no `approved`, so its metric always asks. Installed programs do not count.

## Status
A number is optional sign, digits and optional decimals, alone on stdout apart from whitespace. Compare `value` with `last.value` and, separately, with `reference.value`:

| Status | When |
|---|---|
| `not measured` | No value this run. `reference` and `last` stay as they were |
| `not comparable` | No earlier value, or its `version` differs from the list's |
| `unchanged` | Equal |
| `improved` / `worsened` | Differs, in the direction `better` says is good / bad |

- Change in percent is `(value - earlier) / |earlier| * 100`, so negative values work; direction comes from `better`, not from its sign. Earlier value `0`: print `n/a` for the percentage; direction still gives the status, and any worsening is flagged.
- **Flagged:** `worsened` with a change above `flag_pct`. Flagging never changes the status: a small drift is still `worsened`.
- The two comparisons are independent: `unchanged` since last run can be `worsened` against the reference, and the report shows both.
- Command or files changed but `version` did not: compare, say so, and ask whether the number still means the same.

## `baseline.json`
```json
{
  "schema": 1,
  "metrics": {
    "<id>": {
      "approved": { "command": "<exact string>", "files": { "<path>": "<blob or tree id>" } },
      "reference": { "value": 0, "version": 1, "date": "YYYY-MM-DD", "commit": "<sha>" },
      "last": { "value": 0, "version": 1, "date": "YYYY-MM-DD", "commit": "<sha>" }
    }
  },
  "findings": {
    "<fingerprint>": { "title": "", "type": "code", "number": 0, "better": "lower", "first_seen": "YYYY-MM-DD" }
  }
}
```
- A yes writes `approved`; a no leaves it as it was. A value writes `last`.
- A metric's first measured value becomes its `reference`; after that only the user's acceptance changes it.
- Keep entries of metrics that did not run. Drop a metric only when it has left the list, and say so.

## Findings
- **Fingerprint:** `<check>:<path or system>:<subject>`, for example `<metric id>:<path>:<function>`. Never a line number, date or measured value. Reuse the baseline's fingerprint for the same problem, also after a file rename.
- **Type:** `code`, `docs`, `ops` (state or action on a running system) or `decision` (the owner has to choose).
- **Number:** the count that decides it, with its source. Without one, tag it `unverified` and store `number: null`.
- **Security-relevant:** record only that the place needs a look, and point to the `security` skill. No exploit detail.

| Status | When |
|---|---|
| `new` | Fingerprint not in the baseline |
| `unchanged` / `worsened` / `improved` | Seen again: same number (or none) / number moved the bad / good way |
| `resolved` | Its check ran again over the same place and no longer finds it. Report it, then drop it |
| `not checked` | Its check or place was not covered this run. Keep it as it was; never call it resolved |

## Surprise scan
Look beyond the list, inside what this run covers, for what is unusually large, old, growing or never reset (files, functions, branches, flags, queues, logs, stored state). Say what each is, with a number.
Check names: `scan-large`, `scan-old`, `scan-growing`, `scan-unreset`; the path is where it lives, the subject its name.
Use git and local files; query a live system only with an approved command. What needs action becomes a finding.

## Report
```markdown
# Audit - <YYYY-MM-DD>
- Repo: <slug> @ <commit> | Scope: <all | path> | Baseline: <commit | none>
## Summary            (what moved and why, flagged first)
## Metrics            | Id | Source | Value | Last (status, %) | Reference (status, %) |
## Findings           per finding:
### <title> [<type>] <status>
- Fingerprint: `<fingerprint>` · Number: <count and how it was got | unverified>
- Where and why it matters: <paths or system, cost>
## Surprise scan      (each item and what it is)
## Negative results   (what was checked and found nothing, with the count checked)
## Not measured       (metric or check: reason)
```
