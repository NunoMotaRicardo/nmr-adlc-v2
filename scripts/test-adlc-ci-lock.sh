#!/usr/bin/env bash
# Fixture test for scripts/adlc-ci-lock: a stub engine records `rm` calls; plain commands stand in
# for the container. Run by check-versions.sh.
set -u
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
command -v flock >/dev/null 2>&1 || { echo "skip: no flock"; exit 0; }
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
export XDG_STATE_HOME="$t/state"
lock="$here/adlc-ci-lock"
fail=0
expect() { # $1 name, $2 expected, $3 actual
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: expected [$2] got [$3]"; fail=1; fi
}
printf '#!/bin/sh\necho "$*" >> "%s/engine.log"\n' "$t" > "$t/engine"; chmod +x "$t/engine"
wait_for() { local i; for i in $(seq 100); do compgen -G "$1" >/dev/null && return 0; sleep 0.05; done; return 1; }
free() { flock -n "$XDG_STATE_HOME/adlc-ci/host.lock" true && echo free || echo held; }

"$lock" run "$t/engine" adlc-ci-1-aaa-1 sh -c 'exit 7' 2>/dev/null; expect "exit status passed through" 7 "$?"
expect "lock free after exit" free "$(free)"

# a queued run starts only after the holder ends; its timeout starts then; it counts as busy
"$lock" run "$t/engine" adlc-ci-1-aaa-1 sh -c "touch $t/a.up; sleep 2; echo A >> $t/order" 2>/dev/null &
wait_for "$t/a.up"
"$lock" run "$t/engine" adlc-ci-2-bbb-1 timeout 1.5 sh -c "sleep 0.2; echo B >> $t/order" 2>"$t/b.err" &
b=$!
wait_for "$XDG_STATE_HOME/adlc-ci/run-adlc-ci-2-bbb-1.*.lock"; sleep 0.3
"$lock" busy adlc-ci-2-bbb; expect "queued run is busy" 0 "$?"
"$lock" busy adlc-ci-9-zzz; expect "unknown prefix is not busy" 1 "$?"
wait "$b"; expect "waiting does not count against the timeout" 0 "$?"
expect "one at a time" "A B" "$(tr '\n' ' ' < "$t/order" | sed 's/ $//')"
expect "wait reported" 1 "$(grep -c 'exit=0 waited=[1-9]' "$t/b.err")"
"$lock" busy adlc-ci-2-bbb; expect "finished run is not busy" 1 "$?"

: > "$t/engine.log"
"$lock" run "$t/engine" adlc-ci-3-ccc-1 timeout 0.2 sleep 5 2>/dev/null; expect "timeout exit status" 124 "$?"
expect "timed out container removed" "rm -f adlc-ci-3-ccc-1" "$(cat "$t/engine.log")"

# a command that ignores TERM is killed, and its container removed
: > "$t/engine.log"; s=$SECONDS
"$lock" run "$t/engine" adlc-ci-3-ccc-2 timeout -k 0.2 0.2 sh -c 'trap "" TERM; sleep 5' 2>/dev/null; expect "ignored TERM: killed" 137 "$?"
expect "ignored TERM: ends at the limit" 1 "$((SECONDS - s < 4))"
expect "ignored TERM: container removed" "rm -f adlc-ci-3-ccc-2" "$(cat "$t/engine.log")"

# TERM: container removed, lock released
: > "$t/engine.log"
"$lock" run "$t/engine" adlc-ci-4-ddd-1 sh -c "touch $t/d.up; exec sleep 30" 2>/dev/null &
p=$!; wait_for "$t/d.up"; kill -TERM "$p"; wait "$p"; expect "TERM exit status" 143 "$?"
expect "TERM removes the container" "rm -f adlc-ci-4-ddd-1" "$(cat "$t/engine.log")"
expect "TERM releases the lock" free "$(free)"

# TERM while queued: exits at once and leaves the holder alone
rm -f "$t/a.up"; : > "$t/engine.log"
"$lock" run "$t/engine" adlc-ci-1-aaa-1 sh -c "touch $t/a.up; sleep 1" 2>/dev/null & a=$!
wait_for "$t/a.up"
"$lock" run "$t/engine" adlc-ci-5-eee-1 true 2>/dev/null & p=$!
wait_for "$XDG_STATE_HOME/adlc-ci/run-adlc-ci-5-eee-1.*.lock"; sleep 0.3; kill -TERM "$p"; wait "$p"
expect "queued TERM exit status" 143 "$?"
"$lock" busy adlc-ci-5-eee; expect "killed queued run is not busy" 1 "$?"
wait "$a"; expect "holder unaffected" 0 "$?"
expect "holder container not touched" "" "$(cat "$t/engine.log")"

# KILL: no trap runs, the lock is still released, the next run removes the leftover container
: > "$t/engine.log"
"$lock" run "$t/engine" adlc-ci-6-fff-1 sh -c "echo \$\$ > $t/f.pid; touch $t/f.up; exec sleep 30" 2>/dev/null &
p=$!; wait_for "$t/f.up"; kill -KILL "$p"; wait "$p" 2>/dev/null
expect "KILL releases the lock" free "$(free)"
"$lock" busy adlc-ci-6-fff; expect "killed run is not busy" 1 "$?"
"$lock" run "$t/engine" adlc-ci-7-abc-1 true 2>/dev/null
expect "leftover container removed" "rm -f adlc-ci-6-fff-1" "$(cat "$t/engine.log")"
kill "$(cat "$t/f.pid")" 2>/dev/null

# a background process left by the command does not keep the lock
"$lock" run "$t/engine" adlc-ci-8-abc-1 sh -c "sleep 30 >/dev/null 2>&1 & echo \$! > $t/g.pid" 2>/dev/null
expect "descendants do not hold the lock" free "$(free)"
kill "$(cat "$t/g.pid")" 2>/dev/null

"$lock" >/dev/null 2>&1; expect "usage" 2 "$?"
exit $fail
