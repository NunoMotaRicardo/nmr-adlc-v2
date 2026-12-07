#!/usr/bin/env bash
# Fixture tests for read-default-config.sh (scratch bare remote + clone under mktemp).
set -u
here=$(cd "$(dirname "$0")" && pwd)
S=$here/read-default-config.sh
T=$(mktemp -d) || exit 1
trap 'rm -rf "$T"' EXIT
fail=0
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
  export READ_DEFAULT_CONFIG_TEST_ORIGIN=$T/remote.git
}
run() { (cd "$T/w" && "$S" "$@" 2>&1); }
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

# token_cmd extraction strictness
setup "${BASE/token_cmd: adlc-bot-token pm/token_cmd: adlc-bot-token pm # x}"; expect_stop "plain value with inline comment" token-cmd pm
setup "${BASE/token_cmd: \"adlc-bot-token coder\"/token_cmd: \"adlc-bot-token coder\" # ok}"; expect_ok "adlc-bot-token coder" token-cmd coder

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
git -C "$T/w" remote set-head origin -a >/dev/null; expect_ok "slug" config
git -C "$T/remote.git" branch master main; git -C "$T/remote.git" symbolic-ref HEAD refs/heads/master
expect_stop "remote HEAD moved" config
git -C "$T/remote.git" symbolic-ref HEAD refs/heads/main
git -C "$T/w" symbolic-ref refs/remotes/origin/HEAD 'refs/remotes/origin/a;b$(id)'; expect_stop "hostile branch name" config
git -C "$T/w" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/-x; expect_stop "leading dash" config
git -C "$T/w" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
git -C "$T/w" remote set-url origin "$T/seed"; expect_stop "origin differs from test origin" config

exit $fail
