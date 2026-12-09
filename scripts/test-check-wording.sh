#!/usr/bin/env bash
# Fixture tests for check-wording.sh (scratch trees under mktemp).
set -u
here=$(cd "$(dirname "$0")" && pwd)
S=$here/check-wording.sh
T=$(mktemp -d) || exit 1
trap 'rm -rf "$T"' EXIT
fail=0
files=(skills/implement/SKILL.md skills/pm/slice.md agents/pm.md agents/reviewer.md docs/sdlc-contract.md
  templates/sdlc/sdlc-config.yml templates/github/ISSUE_TEMPLATE/target/work-item.yml .sdlc/sdlc-config.yml
  wiki/Workflow-Overview.md wiki/Planning-and-PM.md)

mk() { # $1 = dir
  rm -rf "$1"
  for f in "${files[@]}"; do mkdir -p "$1/$(dirname "$f")"; echo "changed lines including tests and specs" > "$1/$f"; done
}
expect() { # $1 = name, $2 = expected exit (0|1), $3 = dir
  "$S" "$3" >/dev/null 2>&1; rc=$?
  if { [[ $2 == 0 && $rc -eq 0 ]] || [[ $2 == 1 && $rc -ne 0 ]]; }; then echo "ok   $1"; else echo "FAIL $1 (rc=$rc)"; fail=1; fi
}

mk "$T/a"; expect "all phrases present passes" 0 "$T/a"
mk "$T/b"; echo "fits (tests included)" >> "$T/b/wiki/Planning-and-PM.md"; expect "stale phrase in wiki fails" 1 "$T/b"
mk "$T/c"; echo "no rule here" > "$T/c/agents/reviewer.md"; expect "missing canonical phrase fails" 1 "$T/c"
mk "$T/d"; rm "$T/d/docs/sdlc-contract.md"; expect "missing required file fails" 1 "$T/d"
mk "$T/e"; mkdir -p "$T/e/plans"; echo "(tests included)" > "$T/e/plans/x.md"; expect "stale phrase outside scanned dirs passes" 0 "$T/e"
"$S" >/dev/null 2>&1 && echo "ok   real repo passes" || { echo "FAIL real repo"; fail=1; }
exit $fail
