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
  for f in skills/implement/SKILL.md docs/sdlc-contract.md agents/{coder,tester,reviewer}.md; do
    echo "unique scratch directory per agent" >> "$1/$f"
    if [[ $f != agents/reviewer.md ]]; then
      echo "hard memory cap with swap disabled" >> "$1/$f"
    fi
  done
}
expect() { # $1 = name, $2 = expected exit (0|1), $3 = dir
  "$S" "$3" >/dev/null 2>&1; rc=$?
  if { [[ $2 == 0 && $rc -eq 0 ]] || [[ $2 == 1 && $rc -ne 0 ]]; }; then echo "ok   $1"; else echo "FAIL $1 (rc=$rc)"; fail=1; fi
}

mk "$T/a"; expect "all phrases present passes" 0 "$T/a"
mk "$T/s"; echo 'including tests and specs' > "$T/s/agents/reviewer.md"; expect "missing reviewer scratch rule fails" 1 "$T/s"
mk "$T/m"; echo 'unique scratch directory per agent' > "$T/m/agents/tester.md"; expect "missing tester memory rule fails" 1 "$T/m"
mk "$T/b"; echo "fits (tests included)" >> "$T/b/wiki/Planning-and-PM.md"; expect "stale phrase in wiki fails" 1 "$T/b"
mk "$T/b2"; echo "fits (Tests Included)" >> "$T/b2/wiki/Planning-and-PM.md"; expect "stale phrase in other case fails" 1 "$T/b2"
mk "$T/b3"; echo "fits (tests  included)" >> "$T/b3/skills/pm/slice.md"; expect "stale phrase with extra spaces fails" 1 "$T/b3"
mk "$T/b4"; printf 'fits (tests\nincluded)\n' >> "$T/b4/agents/pm.md"; expect "stale phrase wrapped across lines fails" 1 "$T/b4"
mk "$T/w"; printf 'lines including\ntests  and specs\n' > "$T/w/agents/pm.md"; expect "wrapped canonical phrase passes" 0 "$T/w"
mk "$T/c"; echo "no rule here" > "$T/c/agents/pm.md"; expect "missing canonical phrase fails" 1 "$T/c"
mk "$T/d"; rm "$T/d/docs/sdlc-contract.md"; expect "missing required file fails" 1 "$T/d"
mk "$T/e"; mkdir -p "$T/e/plans"; echo "(tests included)" > "$T/e/plans/x.md"; expect "stale phrase outside scanned dirs passes" 0 "$T/e"
"$S" >/dev/null 2>&1 && echo "ok   real repo passes" || { echo "FAIL real repo"; fail=1; }
exit $fail
