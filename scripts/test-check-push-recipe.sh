#!/usr/bin/env bash
# Fixture tests for check-push-recipe.sh (scratch trees under mktemp).
set -u
here=$(cd "$(dirname "$0")" && pwd)
S=$here/check-push-recipe.sh
T=$(mktemp -d) || exit 1
trap 'rm -rf "$T"' EXIT
fail=0

mk() { # $1 = name, $2 = file content, $3 = optional path inside the fixture tree
  local p=$T/$1/${3:-agents/a.md}
  mkdir -p "${p%/*}"; printf '%s\n' "$2" > "$p"
}
expect() { # $1 = name, $2 = expected exit (0|1), $3 = optional stderr substring
  out=$("$S" "$T/$1" 2>&1 >/dev/null); rc=$?
  ok=0
  [[ $rc -eq $2 ]] && ok=1
  [[ -n ${3:-} && $out != *"$3"* ]] && ok=0
  if [[ $ok -eq 1 ]]; then echo "ok   $1"; else echo "FAIL $1 (rc=$rc) $out"; fail=1; fi
}

good='git -c credential.helper= -c credential.helper="!gh auth git-credential" push'
bad='git -c credential.helper="!gh auth git-credential" push'

mk good "Run \`GH_TOKEN=x $good\`."
expect good 0

mk bad "line one
Run \`GH_TOKEN=x $bad\`."
expect bad 1 "agents/a.md:2:"

mk bad_skills "$bad" skills/x/SKILL.md
expect bad_skills 1 "skills/x/SKILL.md:1:"

mk bad_docs "$bad" docs/contract.md
expect bad_docs 1 "docs/contract.md:1:"

mk quoted_empty "git -c credential.helper=\"\" -c credential.helper='!gh auth git-credential' push
git -c credential.helper='' -c \"credential.helper=!gh auth git-credential\" push
git -c 'credential.helper=' -c credential.helper=\"!/usr/bin/gh auth git-credential\" push"
expect quoted_empty 0

mk quoted_bad "git -c \"credential.helper=!gh auth git-credential\" push"
expect quoted_bad 1

mk single_quoted_bad "git -c credential.helper='!gh auth git-credential' push"
expect single_quoted_bad 1

mk abs_path_bad 'git -c credential.helper="!/usr/bin/gh auth git-credential" push'
expect abs_path_bad 1

mk reset_after "git -c credential.helper=\"!gh auth git-credential\" -c credential.helper= push"
expect reset_after 1

mk nonempty_first "git -c credential.helper=store -c credential.helper=\"!gh auth git-credential\" push"
expect nonempty_first 1

mk second_bad "Use \`$good\`, not \`$bad\`."
expect second_bad 1

mk fragment_bad "\`$good\` or just add \`-c credential.helper=\"!gh auth git-credential\"\`."
expect fragment_bad 1

mk other_command_reset "git -c credential.helper= fetch && $bad"
expect other_command_reset 1

mk continuation_ok '```bash
GH_TOKEN=x git -c credential.helper= \
  -c credential.helper="!gh auth git-credential" push
```'
expect continuation_ok 0

mk continuation_bad '```bash
echo hi
GH_TOKEN=x git \
  -c credential.helper="!gh auth git-credential" push
```'
expect continuation_bad 1 "agents/a.md:3:"

mk unrelated "git push origin main; the gh auth git-credential helper."
expect unrelated 0

mk fork_unguarded 'Push with `HEAD:<headRefName>`.' skills/x/SKILL.md
expect fork_unguarded 1 "isCrossRepository"

mk fork_guarded 'Push with `HEAD:<headRefName>` only when `isCrossRepository` is `false`.' skills/x/SKILL.md
expect fork_guarded 0

mkdir -p "$T/empty"
expect empty 2
expect nonexistent 2

# a grep that errors must not read as "no files, nothing wrong"
mkdir "$T/shim"; printf '#!/bin/bash\nexit 2\n' > "$T/shim/grep"; chmod +x "$T/shim/grep"
PATH=$T/shim:$PATH expect bad 2 "cannot list the files"

# the reset behaves as the lint assumes: an ambient URL-scoped helper no longer answers first
ambient='!f() { echo username=ambient; echo password=a; }; f'
role='!f() { echo username=role; echo password=r; }; f'
got=$(printf 'protocol=https\nhost=example.invalid\n\n' |
  HOME=$T GIT_CONFIG_NOSYSTEM=1 XDG_CONFIG_HOME=$T GIT_CONFIG_COUNT=1 \
  GIT_CONFIG_KEY_0=credential.https://example.invalid.helper GIT_CONFIG_VALUE_0=$ambient \
  git -C "$T" -c credential.helper= -c credential.helper="$role" credential fill | grep '^username=')
if [[ $got == username=role ]]; then echo "ok   reset_wins"; else echo "FAIL reset_wins: $got"; fail=1; fi

exit $fail
