#!/usr/bin/env bash
# Lint agents/*.md: every `gh` command in a code span or fenced block must carry a per-command
# GH_TOKEN= prefix, and GH_TOKEN must never be exported (an exported App token replaces local git credentials).
# A `gh` mention is a command only when it has a subcommand plus at least one more token (`gh pr view`);
# bare `gh` or `gh api` in prose is a name reference and is not flagged.
set -u
dir=${1:-$(dirname "$0")/../agents}
[[ -d $dir ]] || { echo "ERROR: $dir is not a directory" >&2; exit 2; }
status=0
for f in "$dir"/*.md; do
  [[ -e $f ]] || continue
  awk -v F="$f" '
    function check(text, ln,   n, segs, i, s, p, pre) {
      if (text ~ /(^|[^A-Za-z0-9_])export[ \t]+GH_TOKEN/) {
        printf "%s:%d: GH_TOKEN is exported; set it per command instead\n", F, ln; bad = 1
      }
      gsub(/;|&&|\|\|?/, "\n", text)
      n = split(text, segs, "\n")
      for (i = 1; i <= n; i++) {
        s = segs[i]
        if (match(s, /(^|[^A-Za-z0-9_.\/-])gh[ \t]+[a-z][a-z-]*[ \t]+[^ \t]/)) {
          pre = substr(s, 1, RSTART)
          if (pre !~ /GH_TOKEN=/) {
            printf "%s:%d: gh command without per-command GH_TOKEN= prefix: %s\n", F, ln, s; bad = 1
          }
        }
      }
    }
    /^[ \t]*```/ { fence = !fence; next }
    {
      if (fence) { check($0, NR); next }
      n = split($0, parts, "`")
      for (i = 2; i <= n; i += 2) check(parts[i], NR)
    }
    END { exit bad }
  ' "$f" >&2 || status=1
done
exit $status
