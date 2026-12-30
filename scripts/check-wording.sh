#!/usr/bin/env bash
# Wording drift guard: keep size and agent safety rules consistent.
# Usage: check-wording.sh [root]   (root defaults to the repo root; fixtures pass their own)
set -u
root=${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}
cd "$root" || exit 1
phrase="including tests and specs"
fail=0

# Lowercased, whitespace runs (including line breaks) collapsed to one space, so a wrapped or
# re-cased phrase still matches.
norm() { tr '[:upper:]' '[:lower:]' < "$1" | tr -s '[:space:]' ' '; }

# Files that state the size rule (listed by the #112 change); each must carry the canonical phrase.
required=(
  skills/implement/SKILL.md
  skills/pm/slice.md
  agents/pm.md
  agents/reviewer.md
  docs/sdlc-contract.md
  templates/sdlc/sdlc-config.yml
  templates/github/ISSUE_TEMPLATE/target/work-item.yml
  .sdlc/sdlc-config.yml
  wiki/Workflow-Overview.md
  wiki/Planning-and-PM.md
)
require_phrase() {
  local phrase=$1 f
  shift
  for f in "$@"; do
    if [[ ! -f "$f" ]]; then
      echo "ERROR: $f: missing (cannot check for '$phrase')" >&2; fail=1
    elif ! norm "$f" | grep -qF "$phrase"; then
      echo "ERROR: $f: canonical phrase '$phrase' is missing" >&2; fail=1
    fi
  done
}
require_phrase "$phrase" "${required[@]}"
brief_files=(skills/implement/SKILL.md docs/sdlc-contract.md agents/coder.md agents/tester.md)
require_phrase "unique scratch directory per agent" "${brief_files[@]}" agents/reviewer.md
require_phrase "hard memory cap with swap disabled" "${brief_files[@]}"

dirs=()
for d in skills agents docs templates wiki .sdlc; do [[ -d "$d" ]] && dirs+=("$d"); done
if ((${#dirs[@]})); then
  while IFS= read -r f; do
    if norm "$f" | grep -qF "(tests included)"; then
      echo "ERROR: $f: stale size wording '(tests included)'; use '$phrase'" >&2; fail=1
    fi
  done < <(grep -rlI . "${dirs[@]}" 2>/dev/null)
fi
exit $fail
