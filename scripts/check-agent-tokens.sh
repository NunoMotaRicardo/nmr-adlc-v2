#!/usr/bin/env bash
# Lint agents/*.md: every `gh` command in a code span or fenced block must carry a per-command
# GH_TOKEN= prefix, and GH_TOKEN must never be exported (an exported App token replaces local git credentials).
# A `gh` mention is a command only when it has a subcommand plus at least one more token (`gh pr view`);
# bare `gh` or `gh api` in prose is a name reference and is not flagged.
# Known limitations: `;` `&&` `|` inside quoted strings still split a command into segments, so a quoted
# separator before `gh` can hide a missing prefix or flag a covered one; code spans cannot cross lines;
# `GH_TOKEN` set outside the same segment (for example an earlier line) does not count.
set -u
dir=${1:-$(dirname "$0")/../agents}
[[ -d $dir ]] || { echo "ERROR: $dir is not a directory" >&2; exit 2; }
status=0
for f in "$dir"/*.md; do
  [[ -e $f ]] || continue
  awk -v F="$f" '
    function check(text, ln,   n, segs, i, s, p, pre) {
      if (text ~ /(^|[^A-Za-z0-9_])(export|typeset[ \t]+-[A-Za-z]*x[A-Za-z]*|declare[ \t]+-[A-Za-z]*x[A-Za-z]*)[ \t]+([^;&|]*[ \t])?GH_TOKEN/) {
        printf "%s:%d: GH_TOKEN is exported; set it per command instead\n", F, ln; bad = 1
      }
      gsub(/;|&&|\|\|?/, "\n", text)
      n = split(text, segs, "\n")
      for (i = 1; i <= n; i++) {
        s = segs[i]
        if (match(s, /(^|[^A-Za-z0-9_.\/-])gh[ \t]+[-A-Za-z][^ \t]*[ \t]+[^ \t]/)) {
          pre = substr(s, 1, RSTART)
          if (pre !~ /(^|[^A-Za-z0-9_])GH_TOKEN=/) {
            printf "%s:%d: gh command without per-command GH_TOKEN= prefix: %s\n", F, ln, s; bad = 1
          }
        }
      }
    }
    function spans(line,   rest, k, acc, found, body) {
      # CommonMark code span: a run of N backticks closes at the next run of exactly N backticks
      rest = line
      while (match(rest, /`+/)) {
        k = RLENGTH; rest = substr(rest, RSTART + RLENGTH)
        acc = ""; found = 0
        while (match(rest, /`+/)) {
          if (RLENGTH == k) { body = acc substr(rest, 1, RSTART - 1); found = 1; rest = substr(rest, RSTART + RLENGTH); break }
          acc = acc substr(rest, 1, RSTART + RLENGTH - 1); rest = substr(rest, RSTART + RLENGTH)
        }
        if (!found) break
        check(body, cur)
      }
    }
    /^[ \t]*(```|~~~)/ { fence = !fence; next }
    {
      if (fence) {
        if ($0 ~ /^[ \t]*#/) next
        # join backslash continuations so a command split over lines is checked as one
        if (buf == "") start = NR
        if ($0 ~ /\\[ \t]*$/) { sub(/\\[ \t]*$/, " "); buf = buf $0; next }
        check(buf $0, start); buf = ""; next
      }
      cur = NR
      spans($0)
    }
    END { exit bad }
  ' "$f" >&2 || status=1
done
exit $status
