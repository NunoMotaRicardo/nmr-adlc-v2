#!/usr/bin/env bash
# Fixture test for scripts/adlc-base-ci-state: stubs gh, adlc-bot-token and read-default-config.sh
# to cover both providers and each result. Run by check-versions.sh.
set -u
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
fail=0
expect() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: expected [$2] got [$3]"; fail=1; fi; }

mkdir "$t/bin" "$t/fix" "$t/scripts"
cp "$here/adlc-base-ci-state" "$t/scripts/"
cat > "$t/scripts/read-default-config.sh" <<'SH'
#!/bin/sh
case "$1" in config) cat "$T_CFG" ;; token-cmd) echo "adlc-bot-token coder" ;; esac
SH
cat > "$t/bin/adlc-bot-token" <<'SH'
#!/bin/sh
echo "tok-$1"
SH
# gh stub: serves $T_FIX/{runs,status,statuses,user}.json by URL and records the GH_TOKEN of each call.
cat > "$t/bin/gh" <<'SH'
#!/bin/sh
echo "${GH_TOKEN:-unset}" >> "$T_FIX/tokens"
case "$2" in
  *check-runs*) cat "$T_FIX/runs.json" ;;
  *statuses*) cat "$T_FIX/statuses.json" ;;
  */status) cat "$T_FIX/status.json" ;;
  user) echo "default-user" ;;
esac
SH
chmod +x "$t/bin/gh" "$t/bin/adlc-bot-token" "$t/scripts/read-default-config.sh"
export T_CFG="$t/cfg" T_FIX="$t/fix"
run() { PATH="$t/bin:$PATH" "$t/scripts/adlc-base-ci-state" "$@" 2>/dev/null; }

gh_case() { # $1 name, $2 runs json, $3 status json, $4 expected
  printf 'ci:\n  provider: github\n' > "$t/cfg"
  echo "$2" > "$t/fix/runs.json"; echo "$3" > "$t/fix/status.json"
  expect "github $1" "$4" "$(run main o/r)"
}
none='{"state":"pending","statuses":[]}'
gh_case success '{"check_runs":[{"status":"completed","conclusion":"success"},{"status":"completed","conclusion":"skipped"}]}' "$none" pass
gh_case "failure" '{"check_runs":[{"status":"completed","conclusion":"success"},{"status":"completed","conclusion":"failure"}]}' "$none" fail
gh_case "status failure" '{"check_runs":[]}' '{"state":"failure","statuses":[{"state":"failure"}]}' fail
gh_case pending '{"check_runs":[{"status":"in_progress","conclusion":null}]}' "$none" pending
gh_case "no runs" '{"check_runs":[]}' "$none" none

printf 'identities:\n  ci:\n    git_name: "ci-bot[bot]"\nci:\n  provider: agent\n  status_context: "adlc/ci"\n' > "$t/cfg"
ag_case() { # $1 name, $2 statuses json, $3 expected
  echo "$2" > "$t/fix/statuses.json"; expect "agent $1" "$3" "$(run main o/r)"
}
st() { echo "[{\"context\":\"adlc/ci\",\"state\":\"$1\",\"created_at\":\"$2\",\"creator\":{\"login\":\"${3:-ci-bot[bot]}\"}}]"; }
ag_case success "$(st success 2026-01-01T00:00:00Z)" pass
ag_case failure "$(st failure 2026-01-01T00:00:00Z)" fail
ag_case pending "$(st pending 2026-01-01T00:00:00Z)" pending
ag_case none "[]" none
ag_case "status from another identity" "$(st success 2026-01-01T00:00:00Z mallory)" none
ag_case "other context" '[{"context":"x","state":"success","created_at":"2026-01-01T00:00:00Z","creator":{"login":"ci-bot[bot]"}}]' none
ag_case "newest wins" '[{"context":"adlc/ci","state":"pending","created_at":"2026-02-01T00:00:00Z","creator":{"login":"ci-bot[bot]"}},{"context":"adlc/ci","state":"success","created_at":"2026-01-01T00:00:00Z","creator":{"login":"ci-bot[bot]"}}]' pending

: > "$t/fix/tokens"; echo "[]" > "$t/fix/statuses.json"
PATH="$t/bin:$PATH" "$t/scripts/adlc-base-ci-state" --role coder main o/r >/dev/null 2>&1
expect "role token used per call" "tok-coder" "$(sort -u "$t/fix/tokens" | tr '\n' ' ' | sed 's/ $//')"
: > "$t/fix/tokens"; env -u GH_TOKEN PATH="$t/bin:$PATH" "$t/scripts/adlc-base-ci-state" main o/r >/dev/null 2>&1
expect "no role leaves GH_TOKEN unset" "unset" "$(sort -u "$t/fix/tokens" | tr '\n' ' ' | sed 's/ $//')"

for args in "" "main" "--role" "main bad" "-x o/r" "--role Bad main o/r" "main o/r extra"; do
  # shellcheck disable=SC2086
  out=$(run $args); rc=0; PATH="$t/bin:$PATH" "$t/scripts/adlc-base-ci-state" $args >/dev/null 2>&1 || rc=$?
  expect "bad usage [$args] exits non-zero" 1 "$([ "$rc" -ne 0 ] && echo 1 || echo 0)"
  expect "bad usage [$args] prints nothing on stdout" "" "$out"
done
printf 'ci:\n  provider: bogus\n' > "$t/cfg"
expect "unknown provider prints nothing" "" "$(run main o/r)"
exit $fail
