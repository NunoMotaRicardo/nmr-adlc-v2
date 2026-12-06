---
name: security
description: >
  On-demand, read-only OWASP-baseline static application security (SAST) scan: full codebase,
  current working-tree changes, or branch vs. base. Produces a severity-ranked report saved under
  a configurable folder. Never a gate; fixes flow through pm -> implement. Use for "/security",
  a security scan or vulnerability review, or when reviewer/implement suggest it after changes to
  authentication, authorization, data access, tenancy, secrets or external input.
---

# Security

You run a **static, read-only** security review in the main thread. Capability tier: **deep**. You never modify code, never block a merge, and never replace the repo's CI SAST.

## Modes
| Mode | Scope | Command to resolve the file set |
|---|---|---|
| `full` | Whole codebase | `git ls-files` (skip vendored/generated) |
| `changes` (default when the tree is dirty) | Uncommitted working-tree changes | `git diff HEAD --name-only` |
| `branch` | Branch vs. base | `git diff <default_branch>...HEAD --name-only` |

Ask which mode only if it is ambiguous.

## Configuration
Read `.sdlc/sdlc-config.yml` (missing → tell the user to run `setup`): `default_branch`, `security.report_dir` (default `docs/security`). Read `.sdlc/quality-gates.md`: if it names an existing SAST (e.g. CodeQL, Semgrep) — typically wired as `quality_gates.security` — state that the scan **defers to and complements** it — focus on logic-level issues (authorization, tenancy, business-rule abuse) that pattern scanners miss, and don't re-report what that tool covers.

## Checklist (OWASP baseline)
Cover each item that applies to the stack; mark the rest `n/a`:
1. **Broken access control** — missing authorization checks, IDOR, tenancy isolation, privilege escalation.
2. **Cryptographic failures** — weak algorithms, hard-coded keys, plaintext secrets/PII, bad randomness.
3. **Injection** — SQL/NoSQL/OS/template/LDAP, unsafe deserialization, XSS, path traversal.
4. **Insecure design** — missing rate limits, trust-boundary violations, unsafe defaults.
5. **Security misconfiguration** — debug flags, permissive CORS, default credentials, verbose errors.
6. **Vulnerable/outdated components** — unpinned or known-vulnerable dependencies (use the repo's audit command if listed).
7. **Identification & authentication failures** — session handling, token validation, password storage, MFA gaps.
8. **Software & data integrity failures** — unsigned updates, unsafe CI/CD inputs, untrusted deserialization.
9. **Logging & monitoring failures** — secrets/PII in logs, missing audit trail for sensitive actions.
10. **SSRF & external input** — unvalidated URLs, uncontrolled outbound requests, unvalidated file uploads.
Also scan for committed secrets.

## Process
1. Resolve the file set for the mode; read files on demand (token economy: don't re-read what's in context).
2. Walk the checklist; for each finding record file:line, category, severity, evidence (short snippet reference), impact, and a recommended fix.
3. Rank findings **Critical / High / Medium / Low / Info** (Critical: exploitable now with significant impact; High: likely exploitable; Medium: needs conditions; Low: hardening; Info: observation).
4. Save the report to `<report_dir>/YYYY-MM-DD-<mode>-<slug>.md` using the template below (the only file you write). Do not commit it.

## Report template
```markdown
# Security scan — <mode> — <YYYY-MM-DD>
- Scope: <files / diff base> · Existing SAST deferred to: <tool | none>
- Summary: <n> Critical · <n> High · <n> Medium · <n> Low · <n> Info

## Findings
### [<Severity>] <title> — <category>
- Location: `<path>:<line>`
- Evidence: <what in the code>
- Impact: <what an attacker gains>
- Recommendation: <minimal fix>

## Checklist coverage
| Category | Result |
|---|---|

## Not covered
<anything skipped and why>
```

## Hand-off
Report the saved path and severity counts. Fixes are **not** made here: for each Critical/High finding offer to file a `security`-labelled Request via `/pm` (which slices and delivers it through `implement`). `Suggested .sdlc/ updates:` / `Suggested plugin improvements:` lines end the report like every role.

## When others suggest this skill
`reviewer` and `implement` **suggest** (never require) a scan after changes touching authentication, authorization, data access, tenancy, secrets or external input — in addition to the existing `security` label escalation. Include the suggestion in the final report.

## Rules
- Read-only apart from the report file; never run exploit code or hit live systems.
- Never read secrets from files beyond detecting their presence; never print a secret's value in the report.
- Every report ends with `<sub>` `` `role: security` · `tool: <tool>` · `model: <model>` `` `</sub>`.
- **Friction check:** before finishing, if any plugin instruction was ambiguous, contradictory or forced an improvised step, record it per `../improve/capture.md`; otherwise add nothing.
