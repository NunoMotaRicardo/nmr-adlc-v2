#!/usr/bin/env bash
# Fixture test for scripts/adlc-ci-engine: stubs docker/podman on PATH to cover each engine mode
# without a real engine. Run by check-versions.sh.
set -u
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
fail=0
expect() { # $1 name, $2 expected, $3 actual
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: expected [$2] got [$3]"; fail=1; fi
}
stub() { # $1 engine, $2 output of the info --format query ("" = info fails)
  mkdir -p "$t/$1-$3"
  printf '#!/bin/sh\ncase "$1" in info) [ -n "%s" ] && { echo "%s"; exit 0; }; exit 1 ;; --version) echo "%s 1.0" ;; esac\n' "$2" "$2" "$1" > "$t/$1-$3/$1"
  chmod +x "$t/$1-$3/$1"
  echo "$t/$1-$3"
}
uid=$(id -u); gid=$(id -g)
p=$(stub docker "[name=seccomp name=rootless]" a); expect "docker rootless flags" "--user 0:0" "$(PATH="$p:$PATH" "$here/adlc-ci-engine" flags docker)"
p=$(stub docker "[name=seccomp]" b);                 expect "docker rootful flags" "--user $uid:$gid" "$(PATH="$p:$PATH" "$here/adlc-ci-engine" flags docker)"
p=$(stub podman "true" c);                          expect "podman rootless flags" "--userns=keep-id --user $uid:$gid" "$(PATH="$p:$PATH" "$here/adlc-ci-engine" flags podman)"
p=$(stub podman "false" d);                         expect "podman rootful flags" "--user $uid:$gid" "$(PATH="$p:$PATH" "$here/adlc-ci-engine" flags podman)"
p=$(stub docker "" e)
PATH="$p:$PATH" "$here/adlc-ci-engine" flags docker >/dev/null 2>&1; expect "unavailable engine: flags fails" 1 "$?"
PATH="$p:$PATH" "$here/adlc-ci-engine" check docker >/dev/null 2>&1; expect "unavailable engine: check fails" 1 "$?"
expect "unreachable reported" 1 "$(PATH="$p:$PATH" "$here/adlc-ci-engine" check docker 2>/dev/null | grep -c '^MISSING engine_reachable')"
"$here/adlc-ci-engine" install </dev/null >/dev/null 2>&1; expect "install refuses without a terminal" 2 "$?"
"$here/adlc-ci-engine" flags rkt >/dev/null 2>&1; expect "unknown engine rejected" 2 "$?"
# verify runs steps with --init, and says what to install when the engine has no init binary
p="$t/noinit"; mkdir -p "$p"
cat > "$p/podman" <<EOF
#!/bin/sh
case "\$1" in info) echo true ;; run) echo "\$@" > "$t/run-args"; echo "Error: lookup init binary: exec: catatonit: not found" >&2; exit 125 ;; esac
EOF
chmod +x "$p/podman"
out=$(PATH="$p:$PATH" "$here/adlc-ci-engine" verify podman)
expect "verify runs with --init" 1 "$(grep -c -- '--init' "$t/run-args")"
expect "missing init binary is named" 1 "$(printf '%s\n' "$out" | grep -c 'install catatonit')"
expect "ci agent step runs with --init" 1 "$(grep -c '<engine> run --init ' "$here/../agents/ci.md")"
exit $fail
