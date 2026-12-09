#!/usr/bin/env bash
# Fixture tests for check-agent-tokens.sh (scratch trees under mktemp).
set -u
here=$(cd "$(dirname "$0")" && pwd)
S=$here/check-agent-tokens.sh
T=$(mktemp -d) || exit 1
trap 'rm -rf "$T"' EXIT
fail=0

mk() { # $1 = name, $2 = file content
  mkdir -p "$T/$1"; printf '%s\n' "$2" > "$T/$1/a.md"
}
expect() { # $1 = name, $2 = expected exit (0|1), $3 = optional stderr substring
  out=$("$S" "$T/$1" 2>&1 >/dev/null); rc=$?
  ok=0
  if [[ $2 == 0 && $rc -eq 0 ]] || [[ $2 == 1 && $rc -ne 0 ]]; then ok=1; fi
  if [[ -n ${3:-} && $out != *"$3"* ]]; then ok=0; fi
  if [[ $ok -eq 1 ]]; then echo "ok   $1"; else echo "FAIL $1 (rc=$rc) $out"; fail=1; fi
}

mk clean 'Run `GH_TOKEN="$(<printed command>)" gh pr view 1` now.
```bash
sha=$(GH_TOKEN="$(<cmd>)" gh pr view 1 --json headRefOid)
GH_TOKEN="$(<cmd>)" git -c credential.helper="!gh auth git-credential" push
```'
expect clean 0

mk missing 'line one
Run `gh pr view 1` now.'
expect missing 1 "a.md:2:"

mk missing_block '```bash
echo hi
gh issue view 3
```'
expect missing_block 1 "a.md:3:"

mk chained 'Run `GH_TOKEN=x gh pr view 1 && gh pr merge 1 --auto`.'
expect chained 1 "a.md:1:"

mk export_span 'Never `export GH_TOKEN=abc` in the shell.'
expect export_span 1 "exported"

mk export_block '```bash
export GH_TOKEN="$(<cmd>)"
```'
expect export_block 1 "a.md:2:"

mk prose 'Use plain gh for these calls, never a generic `gh` wrapper such as `ngh`; the `gh api` call. Never export GH_TOKEN in prose.'
expect prose 0

mk subshell_missing '```bash
sha=$(gh pr view 1 --json headRefOid)
```'
expect subshell_missing 1 "a.md:2:"

mk subshell_ok '```bash
sha=$(GH_TOKEN="$(<cmd>)" gh pr view 1 --json headRefOid)
```'
expect subshell_ok 0

mk env_wrapper_ok 'Run `env GH_TOKEN=x gh pr view 1`.'
expect env_wrapper_ok 0

mk env_wrapper_missing 'Run `env FOO=x gh pr view 1`.'
expect env_wrapper_missing 1 "a.md:1:"

mk pipe_missing '```bash
echo x | gh pr comment 1 --body hi
```'
expect pipe_missing 1 "a.md:2:"

mk pipe_ok '```bash
echo x | GH_TOKEN=a gh pr comment 1 --body hi
```'
expect pipe_ok 0

mk indented_fence '- step
  ```bash
  gh pr view 1
  ```'
expect indented_fence 1 "a.md:3:"

mk export_bare_name '```bash
export  GH_TOKEN
```'
expect export_bare_name 1 "exported"

mk twoprefix_ok '```bash
FOO=1 GH_TOKEN=a gh pr view 1
```'
expect twoprefix_ok 0

"$S" /nonexistent >/dev/null 2>&1; [[ $? -eq 2 ]] && echo "ok   bad dir" || { echo "FAIL bad dir"; fail=1; }
exit $fail
