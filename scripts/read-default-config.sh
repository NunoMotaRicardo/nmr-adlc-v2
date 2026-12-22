#!/usr/bin/env bash
# Read .sdlc/sdlc-config.yml from the origin default branch, never from a PR checkout.
# Usage: read-default-config.sh config | token-cmd <role> | git-identity <role> | audit-manifest | url-ok <url> <slug>
# Prints the origin config text, the allowlisted token_cmd, git_name and git_email (two lines), or "# <sha>" and the
# origin .sdlc/audit.yml; exits 1 with "STOP: ..." on any failure (audit-manifest: 3 when origin has no such file).
# Procedure and rules: docs/sdlc-contract.md -> "Reading config from the default branch".
set -u
export LC_ALL=C

stop() { echo "STOP: $*" >&2; exit 1; }

url_ok() { # $1 url, $2 slug
  case "$1" in
    "https://github.com/$2" | "https://github.com/$2.git" | "git@github.com:$2" | "git@github.com:$2.git" | \
      "ssh://git@github.com/$2" | "ssh://git@github.com/$2.git") return 0 ;;
  esac
  return 1
}

# Strict-subset parser (no YAML library): prints the normalised trusted blocks of stdin or exits 1.
# Rejects (byte check, whole file) invalid UTF-8, C0 controls other than LF, C1 controls incl. NEL, U+2028/U+2029, BOM and
# bidi/format controls (YAML 1.1 parsers treat NEL/U+2028/U+2029 as line breaks, so a comment could hide a line); other
# UTF-8 is allowed in comments and untrusted blocks but never in the trusted blocks. Also rejects top-level lines that are not `key:`, the trusted keys anywhere but one plain top-level
# occurrence, and inside trusted blocks anything but `key: scalar`/`- scalar` where scalar is plain or
# simply quoted (no block scalars, flow style, anchors, aliases, tags, merge keys).
bytes_ok() ( # $1 file: valid UTF-8, no control/line-break/format characters other than LF
  # Subshell, so pipefail stays local: success needs every tool to exit 0. No `grep -P` (absent on macOS/BSD).
  set -o pipefail
  iconv -f UTF-8 -t UTF-8 < "$1" >/dev/null 2>&1 || exit 1
  # Match on a hex dump; the last two bytes of each dump line carry over so a split sequence still matches.
  od -An -v -tx1 < "$1" 2>/dev/null | awk '
    NF == 0 { next }
    { $1 = $1; line = " " tail " " $0; tail = $(NF - 1) " " $NF }
    line !~ /^[0-9a-f ]+$/ { exit 1 }
    line ~ / (0[0-9b-f]|1[0-9a-f]|7f)/ { exit 1 }
    line ~ / c2 [89][0-9a-f]| e2 80 (8[b-f]|a[89a-e])| e2 81 a[0-9]| ef bb bf/ { exit 1 }' 2>/dev/null
)

strict_blocks() {
  local f rc; f=$(mktemp) || return 1
  cat > "$f" || { rm -f "$f"; echo "STOP: cannot copy the config for checking" >&2; return 1; }
  bytes_ok "$f" || { rm -f "$f"; echo "STOP: unsupported config syntax: invalid UTF-8, control, line-break or format character" >&2; return 1; }
  strict_awk < "$f"; rc=$?; rm -f "$f"; return $rc
}

strict_awk() {
  awk '
  function fail(m) { print "STOP: unsupported config syntax: " m " (line " NR ")" > "/dev/stderr"; failed = 1; exit 1 }
  function scalar(v,   q) {
    if (v ~ /^"/) { if (v !~ /^"[^"\\]*"( +#.*)?$/) fail("quoted value"); sub(/^"/, "", v); sub(/"( +#.*)?$/, "", v); return "\"" v "\"" }
    if (v ~ /^\047/) { if (v !~ /^\047[^\047]*\047( +#.*)?$/) fail("quoted value"); sub(/^\047/, "", v); sub(/\047( +#.*)?$/, "", v); return "\047" v "\047" }
    if (v ~ /^[|>{\[&*!%@`?,\]}]/) fail("value style")
    sub(/ +#.*$/, "", v); sub(/ +$/, "", v)
    if (v == "" || v ~ /: / || v ~ /:$/ || v ~ /<</) fail("plain value")
    return v
  }
  BEGIN { split("github identities self_improvement", t, " "); for (i in t) trusted[t[i]] = 1 }
  /^[ ]*(#|$)/ { next }
  /[^ -~]/ && ((cur && /^ /) || /^(github|identities|self_improvement)[ ]*:/) { fail("non-ASCII in a trusted block") }
  /<</ && cur { fail("merge key") }
  {
    if ($0 ~ /(^|[^A-Za-z0-9_])(github|identities|self_improvement)["\047]?[ ]*:/ && $0 !~ /^(github|identities|self_improvement):/) fail("trusted key outside its top-level line")
    if ($0 ~ /\?[ ]+(github|identities|self_improvement)/) fail("complex key")
  }
  /^[^ ]/ {
    if ($0 !~ /^[A-Za-z_][A-Za-z0-9_]*:( |$)/) fail("top-level line")
    key = $0; sub(/:.*/, "", key)
    cur = (key in trusted)
    if (cur) {
      if (++seen[key] > 1) fail("duplicate " key)
      if ($0 !~ /^[A-Za-z_]+:[ ]*(#.*)?$/) fail("inline value on " key)
      print key ":"
    }
    next
  }
  cur {
    line = $0; match(line, /^ +/); ind = substr(line, 1, RLENGTH); rest = substr(line, RLENGTH + 1)
    if (rest ~ /^- /) { sub(/^- +/, "", rest); print ind "- " scalar(rest); next }
    if (rest !~ /^[A-Za-z0-9_.-]+:( |$)/) fail("block line")
    k = rest; sub(/:.*/, "", k); v = rest; sub(/^[^:]*: */, "", v)
    if (v == "" || v ~ /^#/) print ind k ":"; else print ind k ": " scalar(v)
  }'
}

extract_block() { # $1 top-level block name, stdin: strict_blocks output
  awk -v b="$1" '$0 == b":" { p=1; print; next } /^[^ ]/ { p=0 } p'
}

extract_token_cmd() { # $1 role, stdin: validated config text
  awk -v role="$1" '
  /^identities:/ { i = 1; next }
  /^[A-Za-z_]/ { i = 0 }
  i && $0 ~ ("^  " role ":[ ]*(#.*)?$") { r = 1; n++; next }
  i && /^  [^ #]/ { r = 0 }
  i && r && /^    token_cmd:/ { v = $0; sub(/^    token_cmd: */, "", v); c++
    if (v ~ /^"/) { if (v !~ /^"[^"\\]+"( +#.*)?$/) bad = 1; sub(/^"/, "", v); sub(/"( +#.*)?$/, "", v) }
    else if (v ~ /^\047/) { if (v !~ /^\047[^\047]+\047( +#.*)?$/) bad = 1; sub(/^\047/, "", v); sub(/\047( +#.*)?$/, "", v) }
    else { if (v ~ /#/ || v ~ /^[|>{\[&*!%@`?,\]}]/ || v == "") bad = 1; sub(/ +$/, "", v) }
    out = v }
  END { if (n != 1 || c != 1 || bad || out == "") exit 1; print out }'
}

# stdin: strict_blocks output (comments already dropped). Prints git_name then git_email for the exact role
# key, only if the role and each field occur exactly once and both values are safe.
extract_git_identity() { # $1 role
  local out name email
  out=$(awk -v role="$1" '
    function unquote(v) { if (v ~ /^["\047]/) v = substr(v, 2, length(v) - 2); return v }
    /^identities:/ { i = 1; next }
    /^[^ ]/ { i = 0 }
    i && $0 ~ ("^  " role ":( |$)") { n++; r = ($0 == "  " role ":"); next }
    i && /^  [^ ]/ { r = 0 }
    i && r && /^    git_name:/ { sub(/^    git_name: */, ""); name = unquote($0); a++ }
    i && r && /^    git_email:/ { sub(/^    git_email: */, ""); email = unquote($0); b++ }
    END { if (n != 1 || a != 1 || b != 1) exit 1; print name; print email }') || return 1
  name=${out%%$'\n'*}; email=${out#*$'\n'}
  # Allowlists: callers put these inside quoted shell words, so no metacharacters.
  local name_re='^[A-Za-z0-9]([][A-Za-z0-9 ._-]*[][A-Za-z0-9._-])?$'
  local email_re='^[A-Za-z0-9][][A-Za-z0-9._+-]*@[A-Za-z0-9][A-Za-z0-9.-]*$'
  [[ $name =~ $name_re && $email =~ $email_re ]] || return 1
  printf '%s\n%s\n' "$name" "$email"
}

[ "${1:-}" = url-ok ] && { url_ok "${2:-}" "${3:-}" && echo ok || stop "origin url does not match slug"; exit; }

mode=${1:-}; role=${2:-}
case "$mode" in config | audit-manifest) ;; token-cmd | git-identity) [[ $role =~ ^[a-z0-9][a-z0-9_-]*$ ]] || stop "invalid role" ;; *) stop "usage: config | token-cmd <role> | git-identity <role> | audit-manifest" ;; esac

top=$(git rev-parse --show-toplevel) || stop "not a git repo"
cd "$top" || stop "cd failed"
wt=.sdlc/sdlc-config.yml
[ -f "$wt" ] || stop "no working-tree config"

w=$(strict_blocks < "$wt") || exit 1
slug=$(printf '%s\n' "$w" | awk '/^github:/{g=1;next} /^[^ ]/{g=0} g&&/^  slug:/{v=$2; gsub(/["\047]/,"",v); print v}')
[[ $slug =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]] || stop "github.slug missing or malformed"

# Compare the raw configured URL, and refuse any url.<base>.insteadOf/pushInsteadOf rewrite (it would
# make `origin` resolve elsewhere than the validated URL); then contact only the validated URL.
raw=$(git config --get remote.origin.url) || stop "no origin"
url_ok "$raw" "$slug" || stop "origin url does not match github.slug"
[ "$(git remote get-url origin)" = "$raw" ] || stop "origin url is rewritten by a url.*.insteadOf setting"

ref=$(git symbolic-ref -q refs/remotes/origin/HEAD) || stop "origin/HEAD unset (run: git remote set-head origin -a)"
b=${ref#refs/remotes/origin/}
[[ $b =~ ^[A-Za-z0-9._/-]+$ && $b != -* ]] || stop "unsafe default branch name"

sym=$(git ls-remote --symref "$raw" HEAD) || stop "ls-remote failed"
remote_b=$(printf '%s\n' "$sym" | awk '$1=="ref:" && $3=="HEAD"{sub(/^refs\/heads\//,"",$2); print $2}')
remote_sha=$(printf '%s\n' "$sym" | awk '$1!="ref:" && $2=="HEAD"{print $1}')
[ -n "$remote_b" ] && [ "$remote_b" = "$b" ] || stop "origin/HEAD differs from remote HEAD"

git fetch -q "$raw" -- "$b" || stop "fetch failed"
sha=$(git rev-parse FETCH_HEAD)
[ "$sha" = "$remote_sha" ] || stop "FETCH_HEAD differs from remote HEAD"
cfg=$(git show "$sha:.sdlc/sdlc-config.yml") && [ -n "$cfg" ] || stop "config unreadable or empty"

a=$(printf '%s\n' "$cfg" | strict_blocks) || exit 1
oslug=$(printf '%s\n' "$a" | awk '/^github:/{g=1;next} /^[^ ]/{g=0} g&&/^  slug:/{v=$2; gsub(/["\047]/,"",v); print v}')
[[ $oslug =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]] || stop "origin github.slug missing or malformed"
url_ok "$raw" "$oslug" || stop "origin url does not match origin github.slug"
[ "$oslug" = "$slug" ] || stop "slug differs"
[ "$(printf '%s\n' "$a" | extract_block github)" = "$(printf '%s\n' "$w" | extract_block github)" ] || stop "github block differs from origin copy"

# Working-tree drift in identities or self_improvement (e.g. a PR editing them) does not stop:
# emit a NOTE on stderr and return origin's FETCH_HEAD copy (never working-tree values/roles).
drift=()
for blk in identities self_improvement; do
  [ "$(printf '%s\n' "$a" | extract_block "$blk")" = "$(printf '%s\n' "$w" | extract_block "$blk")" ] || drift+=("$blk")
done

# Prints "# <sha>" and .sdlc/audit.yml as committed at $sha (its commands get executed: never the working copy).
# The blob goes through a file because shell variables drop NUL bytes and trailing newlines.
audit_manifest() {
  local m=.sdlc/audit.yml entry fmode type oid _
  entry=$(git --no-replace-objects ls-tree "$sha" -- "$m") || stop "ls-tree failed"
  if [ -z "$entry" ]; then
    [ ! -e "$m" ] && [ ! -L "$m" ] || echo "NOTE: $m exists only in the working tree; it is not used" >&2
    echo "NO_MANIFEST: $m is not on the default branch" >&2
    exit 3
  fi
  read -r fmode type oid _ <<< "$entry"
  case "$fmode $type" in "100644 blob" | "100755 blob") ;; *) stop "origin $m is not a regular file" ;; esac
  tmp=$(mktemp) || stop "mktemp failed"
  trap 'rm -f "$tmp"' EXIT
  git --no-replace-objects cat-file blob "$oid" > "$tmp" || stop "origin $m unreadable"
  [ -s "$tmp" ] || stop "origin $m is empty"
  bytes_ok "$tmp" || stop "origin $m fails the byte check: invalid UTF-8, control, line-break or format character"
  [ ! -L "$m" ] && [ -f "$m" ] && cmp -s "$tmp" "$m" || echo "NOTE: working-tree $m differs from origin; using origin copy" >&2
  printf '# %s\n' "$sha"
  cat "$tmp" || stop "cannot print $m"
}

if [ "$mode" = audit-manifest ]; then
  audit_manifest
elif [ "$mode" = config ]; then
  [ "${#drift[@]}" -eq 0 ] || echo "NOTE: working-tree ${drift[*]} differs from origin; using origin copy" >&2
  printf '%s\n' "$cfg"
elif [ "$mode" = git-identity ]; then
  id=$(printf '%s\n' "$a" | extract_git_identity "$role") || stop "git_name and git_email for role not found exactly once, or unsafe value"
  [ "${#drift[@]}" -eq 0 ] || echo "NOTE: working-tree ${drift[*]} differs from origin; using origin copy" >&2
  printf '%s\n' "$id"
else
  tc=$(printf '%s\n' "$cfg" | extract_token_cmd "$role") || stop "token_cmd for role not found or not a plain/simply quoted value"
  # Allowlist: only the reference helper with a role argument; callers exec it directly, never via a shell.
  [[ $tc =~ ^adlc-bot-token\ [a-z0-9][a-z0-9_-]*$ ]] || stop "token_cmd is not 'adlc-bot-token <role>' (allowlist ^adlc-bot-token [a-z0-9][a-z0-9_-]*\$)"
  [ "${#drift[@]}" -eq 0 ] || echo "NOTE: working-tree ${drift[*]} differs from origin; using origin copy" >&2
  printf '%s\n' "$tc"
fi
