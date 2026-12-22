#!/usr/bin/env bash
# Lint agents/, skills/ and docs/: a push recipe that adds the gh credential helper must first reset the
# helper list with an empty `-c credential.helper=`. Git helpers accumulate and are asked in order, so
# without the reset an ambient helper answers before the role token.
# Usage: check-push-recipe.sh [root]   (root defaults to the repo root; fixtures pass their own)
# It also rejects a `HEAD:<headRefName>` push instruction whose line does not name `isCrossRepository`:
# for a fork PR that push lands on a same-named branch of the base repository.
# Known limitation: only the `-c credential.helper=...` command-line form is checked.
set -u
root=${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}
cd "$root" 2>/dev/null || { echo "ERROR: $root is not a directory" >&2; exit 2; }
dirs=()
for d in agents skills docs; do [[ -d $d ]] && dirs+=("$d"); done
((${#dirs[@]})) || { echo "ERROR: $root has no agents/, skills/ or docs/" >&2; exit 2; }
status=0
# grep exits 1 for "no text files"; 2 or more is an error and must not read as an empty, clean list
files=$(grep -rlI . "${dirs[@]}"); rc=$?
((rc <= 1)) || { echo "ERROR: cannot list the files to check (grep exit $rc)" >&2; exit 2; }
while IFS= read -r f; do
  [[ -n $f ]] || continue
  awk -v F="$f" '
    BEGIN {
      q = "[\"\047]"
      helper = "credential\\.helper=" q "?![^ \t\"\047`]*gh[ \t]+auth[ \t]+git-credential"
      reset = "(^|[ \t])-c[ \t]+(credential\\.helper=(\"\"|\047\047)?|\"credential\\.helper=\"|\047credential\\.helper=\047)[ \t]"
    }
    function check(line, ln,   l, off, len, seg) {
      l = tolower(line); off = 1
      while (match(substr(l, off), helper)) {
        len = RLENGTH
        # only the text of this git command counts: since the previous helper, after its last `git `
        seg = substr(l, off, RSTART - 1); off += RSTART - 1 + len
        while (match(seg, /(^|[^a-z0-9_.-])git[ \t]+/)) seg = substr(seg, RSTART + RLENGTH)
        if (seg !~ reset) {
          printf "%s:%d: gh credential helper added without resetting the list first (`-c credential.helper=`)\n", F, ln
          bad = 1
        }
      }
    }
    {
      if (index($0, "HEAD:<headRefName>") && !index($0, "isCrossRepository")) {
        printf "%s:%d: push to HEAD:<headRefName> without an isCrossRepository check\n", F, NR
        bad = 1
      }
      if (buf == "") start = NR
      if ($0 ~ /\\[ \t]*$/) { sub(/\\[ \t]*$/, " "); buf = buf $0; next }
      check(buf $0, start); buf = ""
    }
    END { if (buf != "") check(buf, start); exit bad }
  ' "$f" >&2 || status=1
done <<< "$files"
exit $status
