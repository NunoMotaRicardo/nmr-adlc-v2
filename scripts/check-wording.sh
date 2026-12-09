#!/usr/bin/env bash
# Wording drift guard: the size rule must read "including tests and specs" wherever it is stated.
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
for f in "${required[@]}"; do
  if [[ ! -f "$f" ]]; then
    echo "ERROR: $f: missing (cannot check for '$phrase')" >&2; fail=1
  elif ! norm "$f" | grep -qF "$phrase"; then
    echo "ERROR: $f: canonical phrase '$phrase' is missing" >&2; fail=1
  fi
done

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
