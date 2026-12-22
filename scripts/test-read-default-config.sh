#!/usr/bin/env bash
# Fixture tests for read-default-config.sh (scratch bare remote + clone under mktemp).
set -u
here=$(cd "$(dirname "$0")" && pwd)
S=$here/read-default-config.sh
T=$(mktemp -d) || exit 1
trap 'rm -rf "$T"' EXIT
fail=0
REAL_GIT=$(command -v git); export REAL_GIT
mkdir "$T/shim"
# Network stand-in: only the validated github URL argument is redirected to the local bare repo;
# every other git behaviour (config, remote get-url, insteadOf expansion) is real.
cat > "$T/shim/git" <<'SH'
#!/bin/bash
args=(); for a in "$@"; do [ "$a" = https://github.com/o/r ] && a=$T_REMOTE; args+=("$a"); done
exec "$REAL_GIT" "${args[@]}"
SH
chmod +x "$T/shim/git"; export T_REMOTE=$T/remote.git
export GIT_CONFIG_GLOBAL=/dev/null GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t

BASE='default_branch: main
github:
  owner: "o"
  slug: "o/r"
# comment
identities:
  coder:
    git_name: "c[bot]"
    token_cmd: "adlc-bot-token coder"
  pm:
    token_cmd: adlc-bot-token pm
self_improvement:
  mode: ask                # ask|auto
  plugin_repo: "o/p"
areas:
  x: y'

setup() { # $1 = origin config text
  rm -rf "$T/remote.git" "$T/seed" "$T/w"
  git init -q --bare -b main "$T/remote.git"
  git init -q -b main "$T/seed"; mkdir "$T/seed/.sdlc"; printf '%s\n' "$1" > "$T/seed/.sdlc/sdlc-config.yml"
  git -C "$T/seed" add . && git -C "$T/seed" commit -qm c && git -C "$T/seed" push -q "$T/remote.git" main
  git clone -q "$T/remote.git" "$T/w"
  git -C "$T/w" config remote.origin.url https://github.com/o/r
}
run() { (cd "$T/w" && PATH=$T/shim:$PATH "$S" "$@" 2>&1); }
expect_ok() { out=$(run "${@:2}") && [[ $out == *"$1"* ]] && echo "ok   : $*" || { echo "FAIL : $* -> $out"; fail=1; }; }
expect_stop() { out=$(run "${@:2}") && { echo "FAIL (passed): $1"; fail=1; } || { [[ $out == STOP:* ]] && echo "ok   : stops: $1" || { echo "FAIL (no STOP): $1 -> $out"; fail=1; }; }; }
expect_drift() { # $1 label, $2 must-contain in stdout, $3 must-not-contain in stdout, ${@:4} args
  local rc=0 out err
  (cd "$T/w" && PATH=$T/shim:$PATH "$S" "${@:4}" >"$T/out" 2>"$T/err") || rc=$?
  out=$(cat "$T/out"); err=$(cat "$T/err")
  if [ "$rc" -eq 0 ] && [[ $out == *"$2"* ]] && [[ $out != *"$3"* ]] && [[ $out != *NOTE:* ]] && [[ $err == *NOTE:* ]]; then
    echo "ok   : drift: $1"
  else
    echo "FAIL : drift: $1 (rc=$rc out=$out err=$err)"; fail=1
  fi
}
variant() { # $1 label, $2 working-tree text (origin = BASE)
  setup "$BASE"; printf '%s\n' "$2" > "$T/w/.sdlc/sdlc-config.yml"; expect_stop "$1" config
}

setup "$BASE"
expect_ok "slug: \"o/r\"" config
expect_ok "adlc-bot-token coder" token-cmd coder
expect_ok "adlc-bot-token pm" token-cmd pm
expect_stop "unknown role" token-cmd nobody
expect_stop "bad role name" token-cmd 'a;b'

# comment-only change is allowed (and emits no NOTE)
printf '%s\n' "${BASE/# comment/# changed}" > "$T/w/.sdlc/sdlc-config.yml"
(cd "$T/w" && PATH=$T/shim:$PATH "$S" config >"$T/out" 2>"$T/err") && [[ $(cat "$T/out") == *slug* ]] && [ -z "$(cat "$T/err")" ] && echo "ok   : comment-only change has no NOTE" || { echo "FAIL : comment-only change"; fail=1; }

# github block drift still stops
variant "github owner differs" "${BASE/owner: \"o\"/owner: \"evil\"}"
variant "github slug differs" "${BASE/slug: \"o\/r\"/slug: \"evil/r\"}"

# self_improvement worktree drift returns origin copy + NOTE on stderr
setup "$BASE"
printf '%s\n' "${BASE/plugin_repo: \"o\/p\"/plugin_repo: \"evil/p\"}" > "$T/w/.sdlc/sdlc-config.yml"
expect_drift "self_improvement config" 'plugin_repo: "o/p"' 'evil/p' config
expect_drift "self_improvement token-cmd" 'adlc-bot-token coder' 'evil' token-cmd coder

# identities worktree drift (edited token_cmd + working-tree-only role) returns origin copy + NOTE and refuses new role
setup "$BASE"
wt_id="${BASE/token_cmd: adlc-bot-token pm/token_cmd: adlc-bot-token evil}"
wt_id="${wt_id/self_improvement:/  ci:
    git_name: \"ci[bot]\"
    token_cmd: \"adlc-bot-token ci\"
self_improvement:}"
printf '%s\n' "$wt_id" > "$T/w/.sdlc/sdlc-config.yml"
expect_drift "identities config" 'token_cmd: adlc-bot-token pm' 'adlc-bot-token evil' config
expect_drift "identities token-cmd existing role" 'adlc-bot-token pm' 'evil' token-cmd pm
expect_stop "working-tree-only role refused" token-cmd ci

# combined identities + self_improvement drift returns origin copy + NOTE
wt_both="${wt_id/plugin_repo: \"o\/p\"/plugin_repo: \"evil/p\"}"
printf '%s\n' "$wt_both" > "$T/w/.sdlc/sdlc-config.yml"
expect_drift "identities + self_improvement drift" 'plugin_repo: "o/p"' 'adlc-bot-token ci' config

# linked git worktree editing identities returns origin copy + NOTE and refuses worktree-only role
setup "$BASE"
git -C "$T/w" worktree add -q -b pr-id "$T/wt-pr" HEAD
printf '%s\n' "$wt_id" > "$T/wt-pr/.sdlc/sdlc-config.yml"
(cd "$T/wt-pr" && PATH=$T/shim:$PATH "$S" token-cmd pm >"$T/out" 2>"$T/err") \
  && [ "$(cat "$T/out")" = "adlc-bot-token pm" ] && [[ $(cat "$T/err") == *NOTE:* ]] \
  && echo "ok   : linked worktree identities drift returns origin token-cmd + NOTE" \
  || { echo "FAIL : linked worktree identities drift"; fail=1; }
out=$(cd "$T/wt-pr" && PATH=$T/shim:$PATH "$S" token-cmd ci 2>&1) \
  && { echo "FAIL (passed): linked worktree-only role"; fail=1; } \
  || { [[ $out == STOP:* ]] && echo "ok   : stops: linked worktree-only role refused" || { echo "FAIL (no STOP): linked worktree-only role -> $out"; fail=1; }; }
git -C "$T/w" worktree remove -f "$T/wt-pr"

# Adversarial drift edge cases (tester): deleted/added trusted blocks, untrusted drift, strict syntax still enforced.
# working-tree deletes identities block entirely -> returns origin copy + NOTE on stderr, never leaks NOTE to stdout
setup "$BASE"
wt_no_id=$(printf '%s\n' "$BASE" | awk '/^identities:/{s=1;next} /^[^ ]/{s=0} !s')
printf '%s\n' "$wt_no_id" > "$T/w/.sdlc/sdlc-config.yml"
expect_drift "working-tree deletes identities (config)" 'token_cmd: adlc-bot-token pm' 'NEVER_MATCH' config
expect_drift "working-tree deletes identities (token-cmd)" 'adlc-bot-token pm' 'NOTE:' token-cmd pm

# working-tree deletes self_improvement block entirely -> returns origin copy + NOTE on stderr
setup "$BASE"
wt_no_si=$(printf '%s\n' "$BASE" | awk '/^self_improvement:/{s=1;next} /^[^ ]/{s=0} !s')
printf '%s\n' "$wt_no_si" > "$T/w/.sdlc/sdlc-config.yml"
expect_drift "working-tree deletes self_improvement" 'plugin_repo: "o/p"' 'NEVER_MATCH' config

# origin has NO identities block, working-tree adds identities -> config returns origin (no identities) + NOTE; token-cmd stops with empty stdout
setup "$wt_no_id"
printf '%s\n' "$BASE" > "$T/w/.sdlc/sdlc-config.yml"
expect_drift "working-tree adds identities absent from origin" 'slug: "o/r"' 'identities:' config
rc=0; (cd "$T/w" && PATH=$T/shim:$PATH "$S" token-cmd pm >"$T/out" 2>"$T/err") || rc=$?
[ "$rc" -ne 0 ] && [ -z "$(cat "$T/out")" ] && [[ $(cat "$T/err") == STOP:* ]] \
  && echo "ok   : stops: working-tree-only identities block refused with empty stdout" \
  || { echo "FAIL : working-tree-only identities block (rc=$rc out=$(cat "$T/out") err=$(cat "$T/err"))"; fail=1; }

# working-tree replaces token_cmd with disallowed command -> returns origin's allowlisted token_cmd + NOTE
setup "$BASE"
printf '%s\n' "${BASE/token_cmd: adlc-bot-token pm/token_cmd: \"evil-bin pm; id\"}" > "$T/w/.sdlc/sdlc-config.yml"
expect_drift "working-tree disallowed token_cmd ignored" 'adlc-bot-token pm' 'evil-bin' token-cmd pm

# strict YAML checks still stop on invalid syntax inside working-tree identities even though drift is allowed
variant "invalid flow map in working-tree identities" "${BASE/token_cmd: adlc-bot-token pm/token_cmd: {a: b}}"

# github block drift beyond owner/slug (added key inside github:) still stops
variant "github block extra key differs" "${BASE/  slug: \"o\/r\"/  slug: \"o\/r\"
  repository: \"r\"}"

# untrusted block edit (areas:) returns origin copy with NO NOTE on stderr
setup "$BASE"
printf '%s\n' "${BASE/  x: y/  x: changed}" > "$T/w/.sdlc/sdlc-config.yml"
rc=0; (cd "$T/w" && PATH=$T/shim:$PATH "$S" config >"$T/out" 2>"$T/err") || rc=$?
[ "$rc" -eq 0 ] && [[ $(cat "$T/out") == *"x: y"* ]] && [[ $(cat "$T/out") != *"x: changed"* ]] && [ -z "$(cat "$T/err")" ] \
  && echo "ok   : untrusted block drift returns origin copy with no NOTE" \
  || { echo "FAIL : untrusted block drift (rc=$rc err=$(cat "$T/err"))"; fail=1; }

variant "quoted key block" "$BASE
\"identities\":
  pm:
    token_cmd: evil"
variant "space before colon" "$BASE
identities :
  pm:
    token_cmd: evil"
variant "top-level flow map" "$BASE
{identities: {pm: {token_cmd: evil}}}"
variant "complex key" "$BASE
? identities
: {pm: {token_cmd: evil}}"
variant "second document" "$BASE
---
identities:
  pm: {token_cmd: evil}"
variant "duplicate identities" "$BASE
identities:
  pm:
    token_cmd: evil"
variant "CRLF" "$(printf '%s\n' "$BASE" | sed 's/$/\r/')"
variant "NEL in whole-line comment" "$(printf '%s\n' "$BASE" | sed 's/^# comment/# c\xc2\x85identities:/')"
variant "NEL in trailing comment" "$(printf '%s\n' "$BASE" | sed 's/^  plugin_repo: "o\/p"/&  # c\xc2\x85    token_cmd: evil/')"
variant "U+2028 in comment" "$(printf '%s\n' "$BASE" | sed 's/^# comment/# c\xe2\x80\xa8identities:/')"
variant "U+2029 in comment" "$(printf '%s\n' "$BASE" | sed 's/^# comment/# c\xe2\x80\xa9identities:/')"
variant "BOM" "$(printf '\xef\xbb\xbf%s\n' "$BASE")"
# the same bytes in the ORIGIN copy must stop too
setup "$(printf '%s\n' "$BASE" | sed 's/^# comment/# c\xc2\x85identities:/')"; expect_stop "NEL in origin copy" config
variant "tab indent" "$BASE
areas:
	identities: x"
variant "nested trusted key" "$BASE
areas:
  identities: x"

# block scalars, flow, anchors, merge keys in trusted blocks (origin identical)
for v in 'token_cmd: |
      echo a' 'token_cmd: >
      echo a' 'token_cmd: {a: b}' 'token_cmd: [a, b]' 'token_cmd: &x a' 'token_cmd: *x' '<<: *x' 'token_cmd: !!str a'; do
  txt=${BASE/token_cmd: adlc-bot-token pm/$v}
  setup "$txt"; expect_stop "trusted syntax: ${v%%$'\n'*}" config
done

# token_cmd allowlist
for bad in 'adlc-bot-token coder; touch x' 'adlc-bot-token $(id)' 'adlc-bot-token `id`' 'adlc-bot-token coder extra' '/usr/bin/id' 'other-bin coder' 'adlc-bot-token Coder' 'adlc-bot-token ' 'adlc-bot-token --refresh' 'adlc-bot-token -coder'; do
  setup "${BASE/token_cmd: adlc-bot-token pm/token_cmd: \"$bad\"}"; expect_stop "allowlist rejects: $bad" token-cmd pm
done
setup "${BASE/token_cmd: adlc-bot-token pm/token_cmd: \"adlc-bot-token my_role-2\"}"; expect_ok "adlc-bot-token my_role-2" token-cmd pm
setup "$BASE"
# UTF-8 policy: allowed in comments and untrusted blocks, never in trusted blocks
setup "$(printf '%s\n' "$BASE" | sed 's/^# comment/# comment \xe2\x80\x94 dash/')"; expect_ok "slug" config
setup "$(printf '%s\n' "$BASE" | sed 's/^  x: y/  x: "y \xe2\x80\x94 z"/')"; expect_ok "slug" config
setup "$(printf '%s\n' "$BASE" | sed 's/^  owner: "o"/  owner: "o\xe2\x80\x94"/')"; expect_stop "em dash in trusted value" config
setup "$(printf '%s\n' "$BASE" | sed 's/^  mode: ask  /  mode: ask  # \xe2\x80\x94 /')"; expect_stop "em dash in trusted trailing comment" config
setup "$(printf '%s\n' "$BASE" | sed 's/^# comment/# c\xff bad utf8/')"; expect_stop "invalid UTF-8" config
setup "$(printf '%s\n' "$BASE" | sed 's/^# comment/# c\xe2\x80\xae bidi/')"; expect_stop "bidi override" config
setup "$(printf '%s\n' "$BASE" | sed 's/^# comment/# c\xc2\x9b csi/')"; expect_stop "C1 control" config
setup "$(printf '%s\n' "$BASE" | sed 's/^# comment/# c\x01 ctl/')"; expect_stop "C0 control" config

# The byte check must not depend on `grep -P` (absent on stock macOS/BSD) and must reject on any tool error.
# The working-tree copy is checked before any network step, so one fixture repo serves every case.
mkdir "$T/nogrepP"
cat > "$T/nogrepP/grep" <<'SH'
#!/bin/bash
for a in "$@"; do case "$a" in --perl-regexp | -[!-]*P* | -P*) echo "grep: invalid option -- P" >&2; exit 2 ;; esac; done
exec "$REAL_GREP" "$@"
SH
chmod +x "$T/nogrepP/grep"; REAL_GREP=$(command -v grep); export REAL_GREP
bytes_case() { # $1 label, $2 printf text put before BASE, $3 shim dir name
  { printf "$2"; printf '%s\n' "$BASE"; } > "$T/w/.sdlc/sdlc-config.yml"
  if out=$(cd "$T/w" && PATH=$T/$3:$T/shim:$PATH "$S" config 2>&1); then echo "FAIL (passed): $1"; fail=1
  elif [[ $out == *"STOP: unsupported config syntax: invalid UTF-8, control, line-break or format character"* ]]; then echo "ok   : stops: $1"
  else echo "FAIL (wrong message): $1 -> $out"; fail=1; fi
}
setup "$BASE"
for c in '\x00' '\x01' '\t' '\x0b' '\r' '\x1b' '\x1f' '\x7f' '\xc2\x80' '\xc2\x85' '\xc2\x9f' \
  '\xe2\x80\x8b' '\xe2\x80\x8f' '\xe2\x80\xa8' '\xe2\x80\xa9' '\xe2\x80\xaa' '\xe2\x80\xae' '\xe2\x81\xa0' '\xe2\x81\xa9' '\xef\xbb\xbf' '\xff'; do
  bytes_case "no grep -P: $c" "# c${c}x\n" nogrepP
done
# a sequence split over two 16-byte dump lines, after its first and its second byte
bytes_case "no grep -P: split after byte 1" '# 3456789012345\xe2\x80\xaex\n' nogrepP
bytes_case "no grep -P: split after byte 2" '# 345678901234\xe2\x80\xaex\n' nogrepP
# neighbours of the rejected ranges, accents and an em dash stay accepted
{ printf '# caf\xc3\xa9 \xc3\x85 \xc2\xa0 \xe2\x80\x8a \xe2\x80\x90 \xe2\x80\x94 \xe2\x80\xaf \xe2\x81\xaa \xef\xbb\xbe ~\n'; printf '%s\n' "$BASE"; } > "$T/w/.sdlc/sdlc-config.yml"
PATH=$T/nogrepP:$PATH expect_ok "slug" config
# each tool missing (127) or failing after complete output: a clean file is still rejected
for t in iconv od awk; do
  real=$(command -v "$t"); mkdir "$T/no-$t" "$T/late-$t"
  printf '#!/bin/bash\nexit 127\n' > "$T/no-$t/$t"
  printf '#!/bin/bash\n"%s" "$@"\nexit 1\n' "$real" > "$T/late-$t/$t"
  chmod +x "$T/no-$t/$t" "$T/late-$t/$t"
  bytes_case "$t missing" '' "no-$t"
  bytes_case "$t fails after its output" '' "late-$t"
done

# git-identity: exactly two stdout lines (name, email), exact role key, fail closed with empty stdout
ID='default_branch: main
github:
  slug: "o/r"
identities:
  coder:
    git_name: "nmr-coder-bot[bot]"
    git_email: "1+nmr-coder-bot[bot]@users.noreply.github.com"   # c
  coder2:
    git_name: Jane Doe
    git_email: '\''jane@example.com'\''
  pm:
    git_name: "p[bot]"
    git_email: "2+p[bot]@users.noreply.github.com"'
gi() { (cd "$T/w" && PATH=$T/shim:$PATH "$S" git-identity "$@" >"$T/out" 2>"$T/err"); }
expect_id() { # $1 role, $2 name, $3 email
  if gi "$1" && [ "$(cat "$T/out")" = "$2"$'\n'"$3" ] && [ "$(wc -l < "$T/out")" -eq 2 ]; then echo "ok   : git-identity $1"
  else echo "FAIL : git-identity $1 -> $(cat "$T/out" "$T/err")"; fail=1; fi
}
expect_no_id() { # $1 label, $2 role
  local rc=0; gi "$2" || rc=$?
  if [ "$rc" -ne 0 ] && [ ! -s "$T/out" ] && [[ $(cat "$T/err") == STOP:* ]]; then echo "ok   : stops: git-identity $1"
  else echo "FAIL : git-identity $1 (rc=$rc out=$(cat "$T/out") err=$(cat "$T/err"))"; fail=1; fi
}
setup "$ID"
expect_id coder 'nmr-coder-bot[bot]' '1+nmr-coder-bot[bot]@users.noreply.github.com'
expect_id coder2 'Jane Doe' 'jane@example.com'
expect_id pm 'p[bot]' '2+p[bot]@users.noreply.github.com'
expect_no_id "unknown role" nobody
expect_no_id "role prefix is not a match" code
expect_no_id "bad role name" 'a;b'
expect_no_id "empty role" ''
id_case() { setup "${ID/"$2"/"$3"}"; expect_no_id "$1" coder; } # $1 label, $2 old, $3 new
N='    git_name: "nmr-coder-bot[bot]"'
E='    git_email: "1+nmr-coder-bot[bot]@users.noreply.github.com"   # c'
id_case "missing name" "$N"$'\n' ''
id_case "missing email" "$E"$'\n' ''
id_case "duplicate name" "$N" "$N"$'\n'"$N"
id_case "duplicate email" "$E" "$E"$'\n'"$E"
id_case "duplicate role" '  coder2:' '  coder:'
id_case "duplicate role, one inline" '  coder2:' $'  coder: x\n  coder2:'
id_case "empty name" "$N" '    git_name: ""'
for bad in 'a; id' 'a $(id)' 'a `id`' 'a|b' 'a&b' 'a<b>' "a'b" '-a' ' a' 'a '; do
  id_case "unsafe name: $bad" "$N" "    git_name: \"$bad\""
done
for bad in 'a@b.com; id' '$(id)@b.com' 'a b@c.com' 'no-at-sign' 'a@b@c' '@b.com' 'a@' '-a@b.com' '<id>+x@b.com'; do
  id_case "unsafe email: $bad" "$E" "    git_email: \"$bad\""
done

# identities drift: default-branch values plus NOTE on stderr
setup "$ID"
printf '%s\n' "${ID//nmr-coder-bot/evil}" > "$T/w/.sdlc/sdlc-config.yml"
expect_drift "identities git-identity" 'nmr-coder-bot[bot]' 'evil' git-identity coder

# the repo's own config and the shipped template must work end to end (slug swapped to the harness repo)
root=$(cd "$here/.." && pwd)
for f in "$root/.sdlc/sdlc-config.yml" "$root/templates/sdlc/sdlc-config.yml"; do
  [ -f "$f" ] || continue
  setup "$(sed 's#^\(  slug:\).*#\1 "o/r"#' "$f")"
  expect_ok "slug" config
  for r in $(awk '/^identities:/{i=1;next} /^[^ #]/{i=0} i&&/^  [a-z0-9_-]+:/{sub(/:.*/,"");gsub(/ /,"");print}' "$f"); do
    [ "$(run token-cmd "$r")" = "adlc-bot-token $r" ] && echo "ok   : $(basename "$(dirname "$(dirname "$f")")")/$r token-cmd" || { echo "FAIL : real config role $r in $f -> $(run token-cmd "$r")"; fail=1; }
    [ "$(run git-identity "$r" | wc -l)" -eq 2 ] && [[ $(run git-identity "$r") != STOP:* ]] && echo "ok   : $r git-identity" || { echo "FAIL : real config git-identity $r in $f -> $(run git-identity "$r")"; fail=1; }
  done
done
setup "$BASE"
# token_cmd extraction strictness
setup "${BASE/token_cmd: adlc-bot-token pm/token_cmd: adlc-bot-token pm # x}"; expect_stop "plain value with inline comment" token-cmd pm
setup "${BASE/token_cmd: \"adlc-bot-token coder\"/token_cmd: \"adlc-bot-token coder\" # ok}"; expect_ok "adlc-bot-token coder" token-cmd coder

# slug read is scoped to github:, a slug key under identities is harmless
setup "${BASE/    git_name: \"c[bot]\"/    slug: x}"; expect_ok "slug: \"o/r\"" config

# origin url / default branch handling
setup "$BASE"
for u in https://github.com/evil/r https://github.com/o/r-fork https://evil.com/github.com/o/r; do
  out=$("$S" url-ok "$u" o/r 2>&1) && { echo "FAIL url $u"; fail=1; } || echo "ok   : url rejected $u"
done
for u in https://github.com/o/r https://github.com/o/r.git git@github.com:o/r.git ssh://git@github.com/o/r; do
  out=$("$S" url-ok "$u" o/r 2>&1) && echo "ok   : url accepted $u" || { echo "FAIL url $u"; fail=1; }
done
expect_ok "slug" config
git -C "$T/w" remote set-head origin -d >/dev/null; expect_stop "origin/HEAD unset" config
git -C "$T/w" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main; expect_ok "slug" config
git -C "$T/remote.git" branch master main; git -C "$T/remote.git" symbolic-ref HEAD refs/heads/master
expect_stop "remote HEAD moved" config
git -C "$T/remote.git" symbolic-ref HEAD refs/heads/main
git -C "$T/w" symbolic-ref refs/remotes/origin/HEAD 'refs/remotes/origin/a;b$(id)'; expect_stop "hostile branch name" config
git -C "$T/w" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/-x; expect_stop "leading dash" config
git -C "$T/w" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
# fork-like origin stops end to end
git -C "$T/w" config remote.origin.url https://github.com/evil/r; expect_stop "fork origin url" config
git -C "$T/w" config remote.origin.url https://github.com/o/r-fork; expect_stop "prefix-match origin url" config
# a malicious url.*.insteadOf in the checked-out repo must not turn a fork into the upstream
git -C "$T/w" config remote.origin.url https://github.com/o/r
git -C "$T/w" config "url.$T/seed.insteadOf" https://github.com/o/r; expect_stop "insteadOf rewrite of the validated url" config
git -C "$T/w" config --unset "url.$T/seed.insteadOf"; expect_ok "slug" config

# audit-manifest: .sdlc/audit.yml from the validated default branch only. One fixture repo; TMPDIR is
# private so a leftover temp file shows.
setup "$BASE"
mkdir "$T/tmp"
am() { rc=0; (cd "$T/w" && TMPDIR=$T/tmp PATH=$T/shim:$PATH "$S" audit-manifest >"$T/out" 2>"$T/err") || rc=$?; }
publish() { git -C "$T/seed" add -A && git -C "$T/seed" commit -qm a && git -C "$T/seed" push -q "$T/remote.git" main; }
am_result() { # $1 label, $2 ok-condition status
  if [ "$2" -eq 0 ] && [ -z "$(ls -A "$T/tmp")" ]; then echo "ok   : audit-manifest $1"
  else echo "FAIL : audit-manifest $1 (rc=$rc out=$(cat -v "$T/out") err=$(cat "$T/err"))"; fail=1; fi
}
am_print() { # $1 label, $2 note|quiet: stdout is exactly "# <sha>" plus the committed bytes
  am
  { echo "# $(git -C "$T/seed" rev-parse HEAD)"; git -C "$T/seed" cat-file blob HEAD:.sdlc/audit.yml; } > "$T/want"
  local e=1
  if [ "$rc" -eq 0 ] && cmp -s "$T/out" "$T/want"; then
    if [ "$2" = note ]; then [[ $(cat "$T/err") == NOTE:*audit.yml* ]] && e=0; else [ ! -s "$T/err" ] && e=0; fi
  fi
  am_result "$1" $e
}
am_fail() { # $1 label, $2 exit code, $3 stderr must contain
  am
  [ "$rc" -eq "$2" ] && [ ! -s "$T/out" ] && [[ $(cat "$T/err") == *"$3"* ]]; am_result "$1" $?
}
A=$T/seed/.sdlc/audit.yml; W=$T/w/.sdlc/audit.yml
am_fail "absent: exit 3" 3 'NO_MANIFEST:'
[[ $(cat "$T/err") != *NOTE:* ]]; am_result "absent: no NOTE" $?
printf 'evil: working-tree-only\n' > "$W"
am_fail "working-tree only: exit 3" 3 'NO_MANIFEST:'
[[ $(cat "$T/err") == *NOTE:*audit.yml* ]]; am_result "working-tree only: NOTE" $?
printf '# caf\xc3\xa9 \xe2\x80\x94\nmetrics:\n  - id: a\n\n' > "$A"; publish
am_print "differing working copy: origin copy + NOTE" note
rm "$W"; am_print "missing working copy: NOTE" note
cp "$A" "$W"; am_print "identical copy: quiet" quiet
ln -sf "$A" "$W"; am_print "symlinked working copy: NOTE" note
rm "$W"; cp "$A" "$W"
chmod +x "$A"; publish; am_print "executable file accepted" quiet
for bad in '' 'a\x00b\n' 'a\tb\n' 'a\r\n' 'a\x1bb\n' 'a\xc2\x85b\n' 'a\xe2\x80\xa8b\n' 'a\xe2\x80\xaeb\n' '\xef\xbb\xbfa\n' 'a\xffb\n'; do
  printf "$bad" > "$A"; publish
  msg='byte check'; [ -n "$bad" ] || msg=empty
  am_fail "rejects content '$bad'" 1 "$msg"
done
rm "$A"; ln -s sdlc-config.yml "$A"; publish; am_fail "rejects committed symlink" 1 'not a regular file'
rm "$A"; mkdir "$A"; echo x > "$A/f"; publish; am_fail "rejects committed directory" 1 'not a regular file'
rm -r "$A"; echo 'metrics: []' > "$A"; publish
# the existing origin and github-block checks apply to this mode too
git -C "$T/w" config remote.origin.url https://github.com/evil/r; am_fail "fork origin url" 1 'origin url does not match'
git -C "$T/w" config remote.origin.url https://github.com/o/r
printf '%s\n' "${BASE/owner: \"o\"/owner: \"evil\"}" > "$T/w/.sdlc/sdlc-config.yml"; am_fail "github block drift" 1 'github block differs'

exit $fail
