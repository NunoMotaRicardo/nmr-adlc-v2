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
variant() { # $1 label, $2 working-tree text (origin = BASE)
  setup "$BASE"; printf '%s\n' "$2" > "$T/w/.sdlc/sdlc-config.yml"; expect_stop "$1" config
}

setup "$BASE"
expect_ok "slug: \"o/r\"" config
expect_ok "adlc-bot-token coder" token-cmd coder
expect_ok "adlc-bot-token pm" token-cmd pm
expect_stop "unknown role" token-cmd nobody
expect_stop "bad role name" token-cmd 'a;b'

# comment-only change is allowed
printf '%s\n' "${BASE/# comment/# changed}" > "$T/w/.sdlc/sdlc-config.yml"; expect_ok "slug" config
variant "value differs" "${BASE/plugin_repo: \"o\/p\"/plugin_repo: \"evil/p\"}"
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

# the repo's own config and the shipped template must work end to end (slug swapped to the harness repo)
root=$(cd "$here/.." && pwd)
for f in "$root/.sdlc/sdlc-config.yml" "$root/templates/sdlc/sdlc-config.yml"; do
  [ -f "$f" ] || continue
  setup "$(sed 's#^\(  slug:\).*#\1 "o/r"#' "$f")"
  expect_ok "slug" config
  for r in $(awk '/^identities:/{i=1;next} /^[^ #]/{i=0} i&&/^  [a-z0-9_-]+:/{sub(/:.*/,"");gsub(/ /,"");print}' "$f"); do
    [ "$(run token-cmd "$r")" = "adlc-bot-token $r" ] && echo "ok   : $(basename "$(dirname "$(dirname "$f")")")/$r token-cmd" || { echo "FAIL : real config role $r in $f -> $(run token-cmd "$r")"; fail=1; }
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

exit $fail
