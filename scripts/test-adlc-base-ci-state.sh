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
# gh stub: serves $T_FIX/{runs,status,statuses,pulls,commit-*,statuses-*,user}.json by URL and records GH_TOKEN.
cat > "$t/bin/gh" <<'SH'
#!/bin/sh
echo "${GH_TOKEN:-unset}" >> "$T_FIX/tokens"
case "$2" in
  *check-runs*) [ -e "$T_FIX/err-runs" ] && { echo "gh: Not Found (HTTP 404)" >&2; exit 1; }; cat "$T_FIX/runs.json" ;;
  */commits/*/statuses*)
    c=$(printf '%s' "$2" | sed 's#.*/commits/\([^/]*\)/statuses.*#\1#')
    [ -e "$T_FIX/err-statuses" ] || [ -e "$T_FIX/err-statuses-$c" ] && { echo "gh: HTTP 500" >&2; exit 1; }
    if [ -e "$T_FIX/statuses-$c.json" ]; then cat "$T_FIX/statuses-$c.json"; else cat "$T_FIX/statuses.json"; fi ;;
  */status) [ -e "$T_FIX/err-status" ] && { echo "gh: HTTP 500" >&2; exit 1; }; cat "$T_FIX/status.json" ;;
  */commits/*/pulls*)
    [ -e "$T_FIX/err-pulls" ] && { echo "gh: HTTP 500" >&2; exit 1; }
    if [ -e "$T_FIX/pulls.json" ]; then cat "$T_FIX/pulls.json"; else echo "[]"; fi ;;
  */commits/*)
    c=$(printf '%s' "$2" | sed 's#.*/commits/##')
    [ -e "$T_FIX/err-commit" ] || [ -e "$T_FIX/err-commit-$c" ] && { echo "gh: HTTP 500" >&2; exit 1; }
    if [ -e "$T_FIX/commit-$c.json" ]; then cat "$T_FIX/commit-$c.json"; else echo "{}"; fi ;;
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
gh_case "101 runs, 100 read, all green is not pass" "{\"total_count\":101,\"check_runs\":[$(python3 -c 'print(",".join(["{\"status\":\"completed\",\"conclusion\":\"success\"}"]*100))')]}" "$none" pending
gh_case "truncated page with a visible failure" '{"total_count":101,"check_runs":[{"status":"completed","conclusion":"failure"}]}' "$none" fail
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

for args in "" "main" "--role" "main bad" "-x o/r" "--role Bad main o/r" "main o/r extra" "../x o/r" "/main o/r" "a/../b o/r" "main ../r" "main o/.."; do
  # shellcheck disable=SC2086
  out=$(run $args); rc=0; PATH="$t/bin:$PATH" "$t/scripts/adlc-base-ci-state" $args >/dev/null 2>&1 || rc=$?
  expect "bad usage [$args] exits non-zero" 1 "$([ "$rc" -ne 0 ] && echo 1 || echo 0)"
  expect "bad usage [$args] prints nothing on stdout" "" "$out"
done
printf 'ci:\n  provider: bogus\n' > "$t/cfg"
expect "unknown provider prints nothing" "" "$(run main o/r)"

# Adversarial edge cases (tester): conclusion mapping, mixed states, API errors must never read as pass.
printf 'ci:\n  provider: github\n' > "$t/cfg"
echo '{"state":"pending","statuses":[]}' > "$t/fix/status.json"
gh_case "neutral+skipped only" '{"check_runs":[{"status":"completed","conclusion":"neutral"},{"status":"completed","conclusion":"skipped"}]}' "$none" pass
gh_case "cancelled run" '{"check_runs":[{"status":"completed","conclusion":"success"},{"status":"completed","conclusion":"cancelled"}]}' "$none" fail
gh_case "timed_out run" '{"check_runs":[{"status":"completed","conclusion":"timed_out"}]}' "$none" fail
gh_case "queued run" '{"check_runs":[{"status":"queued","conclusion":null}]}' "$none" pending
gh_case "failure beats in_progress" '{"check_runs":[{"status":"in_progress","conclusion":null},{"status":"completed","conclusion":"failure"}]}' "$none" fail
gh_case "runs pass, combined status pending" '{"check_runs":[{"status":"completed","conclusion":"success"}]}' '{"state":"pending","statuses":[{"state":"pending"}]}' pending
gh_case "runs pass, combined status success" '{"check_runs":[{"status":"completed","conclusion":"success"}]}' '{"state":"success","statuses":[{"state":"success"}]}' pass
gh_case "status success only" '{"check_runs":[]}' '{"state":"success","statuses":[{"state":"success"}]}' pass
gh_case "status error" '{"check_runs":[]}' '{"state":"error","statuses":[{"state":"error"}]}' fail
gh_case "runs fail, status success" '{"check_runs":[{"status":"completed","conclusion":"failure"}]}' '{"state":"success","statuses":[{"state":"success"}]}' fail
gh_case "garbage json prints nothing" 'not json' "$none" ""
for e in runs status; do
  : > "$t/fix/err-$e"; gh_case "API error on $e prints nothing" '{"check_runs":[{"status":"completed","conclusion":"success"}]}' '{"state":"success","statuses":[{"state":"success"}]}' ""
  rc=0; PATH="$t/bin:$PATH" "$t/scripts/adlc-base-ci-state" main o/r >/dev/null 2>&1 || rc=$?
  expect "API error on $e exits non-zero" 1 "$([ "$rc" -ne 0 ] && echo 1 || echo 0)"; rm "$t/fix/err-$e"
done

printf 'identities:\n  ci:\n    git_name: "ci-bot[bot]"\nci:\n  provider: agent\n' > "$t/cfg"
ag_case "default context adlc/ci" "$(st success 2026-01-01T00:00:00Z)" pass
ag_case "error state" "$(st error 2026-01-01T00:00:00Z)" fail
ag_case "login without [bot] suffix matches" "$(st success 2026-01-01T00:00:00Z ci-bot)" pass
ag_case "newer foreign pending does not mask own success" '[{"context":"adlc/ci","state":"pending","created_at":"2026-03-01T00:00:00Z","creator":{"login":"mallory"}},{"context":"adlc/ci","state":"success","created_at":"2026-01-01T00:00:00Z","creator":{"login":"ci-bot[bot]"}}]' pass
ag_case "older success, newer failure" '[{"context":"adlc/ci","state":"success","created_at":"2026-01-01T00:00:00Z","creator":{"login":"ci-bot[bot]"}},{"context":"adlc/ci","state":"failure","created_at":"2026-02-01T00:00:00Z","creator":{"login":"ci-bot[bot]"}}]' fail
ag_case "null creator" '[{"context":"adlc/ci","state":"success","created_at":"2026-01-01T00:00:00Z","creator":null}]' none
: > "$t/fix/err-statuses"; ag_case "API error prints nothing" "$(st success 2026-01-01T00:00:00Z)" ""; rm "$t/fix/err-statuses"
printf 'identities:\n  tester:\n    git_name: "t-bot[bot]"\nci:\n  provider: agent\n' > "$t/cfg"
ag_case "falls back to tester identity" "$(st success 2026-01-01T00:00:00Z t-bot[bot])" pass
ag_case "tester fallback rejects ci-bot" "$(st success 2026-01-01T00:00:00Z ci-bot[bot])" none
printf 'ci:\n  provider: agent\n' > "$t/cfg"
ag_case "default gh user fallback" "$(st success 2026-01-01T00:00:00Z default-user)" pass
printf 'ci:\n  provider: agent\n  status_context: "a;b"\n' > "$t/cfg"
expect "unsafe status_context prints nothing" "" "$(run main o/r)"
printf 'role: standalone\n' > "$t/cfg"; echo '{"check_runs":[]}' > "$t/fix/runs.json"; echo "$none" > "$t/fix/status.json"
expect "no ci block defaults to github (none)" "none" "$(run main o/r)"
# Token never leaks to the environment of the caller or of children other than the gh call.
printf 'ci:\n  provider: github\n' > "$t/cfg"
envout=$(PATH="$t/bin:$PATH" bash -c '"$1" --role coder main o/r >/dev/null 2>&1; env | grep -c "tok-coder"' _ "$t/scripts/adlc-base-ci-state")
expect "token not exported to caller env" "0" "$envout"
rc=0; out=$(PATH="$t/bin:$PATH" "$t/scripts/adlc-base-ci-state" --role coder main o/r 2>&1 >/dev/null | grep -c "tok-coder"); expect "token not echoed to stderr" "0" "$out"

# Agent CI merged-PR tree-SHA fallback (when <ref> has no status of its own).
printf 'identities:\n  ci:\n    git_name: "ci-bot[bot]"\nci:\n  provider: agent\n  status_context: "adlc/ci"\n' > "$t/cfg"
reset_fb() {
  rm -f "$t/fix"/commit-*.json "$t/fix"/statuses-*.json "$t/fix/pulls.json" "$t/fix"/err-commit* "$t/fix"/err-pulls "$t/fix"/err-statuses-*
  echo "[]" > "$t/fix/statuses.json"
}
setup_fb() { # $1 ref, $2 ref_sha, $3 ref_tree, $4 pulls json, $5 head_sha, $6 head_tree, $7 head statuses json
  reset_fb
  echo "{\"sha\":\"$2\",\"commit\":{\"tree\":{\"sha\":\"$3\"}}}" > "$t/fix/commit-$1.json"
  echo "$4" > "$t/fix/pulls.json"
  if [ -n "$5" ]; then
    echo "{\"sha\":\"$5\",\"commit\":{\"tree\":{\"sha\":\"$6\"}}}" > "$t/fix/commit-$5.json"
    echo "$7" > "$t/fix/statuses-$5.json"
  fi
}

pr_merged='[{"merged_at":"2026-01-01T00:00:00Z","merge_commit_sha":"sha-main","head":{"sha":"sha-head"}}]'
pr_unmerged='[{"merged_at":null,"merge_commit_sha":"sha-main","head":{"sha":"sha-head"}}]'
pr_other_merge='[{"merged_at":"2026-01-01T00:00:00Z","merge_commit_sha":"sha-other","head":{"sha":"sha-head"}}]'

setup_fb main sha-main tree-1 "$pr_merged" sha-head tree-1 "$(st success 2026-01-01T00:00:00Z)"
expect "agent fallback tree-matched pass (branch ref)" pass "$(run main o/r)"

setup_fb sha-main sha-main tree-1 "$pr_merged" sha-head tree-1 "$(st success 2026-01-01T00:00:00Z)"
expect "agent fallback tree-matched pass (sha ref)" pass "$(run sha-main o/r)"

setup_fb main sha-main tree-1 "$pr_merged" sha-head tree-1 "$(st failure 2026-01-01T00:00:00Z)"
expect "agent fallback tree-matched fail" fail "$(run main o/r)"

setup_fb main sha-main tree-1 "$pr_merged" sha-head tree-1 "$(st pending 2026-01-01T00:00:00Z)"
expect "agent fallback tree-matched pending" pending "$(run main o/r)"

setup_fb main sha-main tree-1 "$pr_merged" sha-head tree-1 "$(st success 2026-01-01T00:00:00Z mallory)"
expect "agent fallback tree-matched foreign identity" none "$(run main o/r)"

setup_fb main sha-main tree-1 "$pr_merged" sha-head tree-2 "$(st success 2026-01-01T00:00:00Z)"
expect "agent fallback differing tree" none "$(run main o/r)"

setup_fb main sha-main tree-1 "$pr_unmerged" sha-head tree-1 "$(st success 2026-01-01T00:00:00Z)"
expect "agent fallback unmerged PR" none "$(run main o/r)"

setup_fb main sha-main tree-1 "$pr_other_merge" sha-head tree-1 "$(st success 2026-01-01T00:00:00Z)"
expect "agent fallback non-matching merge_commit_sha" none "$(run main o/r)"

setup_fb main sha-main tree-1 "[]" "" "" ""
expect "agent fallback direct commit" none "$(run main o/r)"

# Direct status on <ref> still wins over fallback.
setup_fb main sha-main tree-1 "$pr_merged" sha-head tree-1 "$(st success 2026-01-01T00:00:00Z)"
echo "$(st failure 2026-01-02T00:00:00Z)" > "$t/fix/statuses-main.json"
expect "agent direct status on ref beats fallback" fail "$(run main o/r)"

# Fallback API errors fail safe to none (exit 0).
for ef in err-commit-main err-pulls err-commit-sha-head err-statuses-sha-head; do
  setup_fb main sha-main tree-1 "$pr_merged" sha-head tree-1 "$(st success 2026-01-01T00:00:00Z)"
  : > "$t/fix/$ef"
  rc=0; out=$(run main o/r) || rc=$?
  expect "agent fallback API error ($ef) prints none" none "$out"
  expect "agent fallback API error ($ef) exits 0" 0 "$rc"
done

exit $fail
