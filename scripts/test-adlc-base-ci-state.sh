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
# macOS stock bash 3.2 has no ${var,,} / ${var^^}: they are a "bad substitution" there.
expect "no bash 4 case expansion in the helper" "" "$(grep -nE '\$\{!?[A-Za-z_0-9@*]+(\[[^]]*\])?(,|\^)' "$here/adlc-base-ci-state")"
cat > "$t/scripts/read-default-config.sh" <<'SH'
#!/bin/sh
[ -e "$T_FIX/drift-note" ] && echo "NOTE: working-tree identities differs from origin; using origin copy" >&2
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
echo "$2" >> "$T_FIX/calls"
case "$2" in
  *check-runs*) [ -e "$T_FIX/err-runs" ] && { echo "gh: Not Found (HTTP 404)" >&2; exit 1; }; cat "$T_FIX/runs.json" ;;
  */commits/*/statuses*)
    c=$(printf '%s' "$2" | sed 's#.*/commits/\(.*\)/statuses.*#\1#' | tr '/' '_')
    [ -e "$T_FIX/err-statuses" ] || [ -e "$T_FIX/err-statuses-$c" ] && { echo "gh: HTTP 500" >&2; exit 1; }
    if [ -e "$T_FIX/statuses-$c.json" ]; then cat "$T_FIX/statuses-$c.json"; else cat "$T_FIX/statuses.json"; fi ;;
  */status) [ -e "$T_FIX/err-status" ] && { echo "gh: HTTP 500" >&2; exit 1; }; cat "$T_FIX/status.json" ;;
  */commits/*/pulls*)
    c=$(printf '%s' "$2" | sed 's#.*/commits/\(.*\)/pulls.*#\1#')
    case "$c" in */*) echo "gh: Not Found (HTTP 404)" >&2; exit 1 ;; esac
    [ -e "$T_FIX/err-pulls" ] && { echo "gh: HTTP 500" >&2; exit 1; }
    if [ -e "$T_FIX/pulls.json" ]; then cat "$T_FIX/pulls.json"; else echo "[]"; fi ;;
  */commits/*)
    c=$(printf '%s' "$2" | sed 's#.*/commits/##' | tr '/' '_')
    [ -e "$T_FIX/err-commit" ] || [ -e "$T_FIX/err-commit-$c" ] && { echo "gh: HTTP 500" >&2; exit 1; }
    if [ -e "$T_FIX/commit-$c.json" ]; then cat "$T_FIX/commit-$c.json"; else echo "{}"; fi ;;
  user) echo "default-user" ;;
esac
SH
chmod +x "$t/bin/gh" "$t/bin/adlc-bot-token" "$t/scripts/read-default-config.sh"
export T_CFG="$t/cfg" T_FIX="$t/fix"
run() { PATH="$t/bin:$PATH" "$t/scripts/adlc-base-ci-state" "$@" 2>/dev/null; }

gh_case() { # $1 name, $2 runs json, $3 status json, $4 expected
  printf 'github:\n  slug: "o/r"\nci:\n  provider: github\n' > "$t/cfg"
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

printf 'github:\n  slug: "o/r"\nidentities:\n  ci:\n    git_name: "ci-bot[bot]"\nci:\n  provider: agent\n  status_context: "adlc/ci"\n' > "$t/cfg"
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
printf 'github:\n  slug: "o/r"\nci:\n  provider: bogus\n' > "$t/cfg"
expect "unknown provider prints nothing" "" "$(run main o/r)"

# Adversarial edge cases (tester): conclusion mapping, mixed states, API errors must never read as pass.
printf 'github:\n  slug: "o/r"\nci:\n  provider: github\n' > "$t/cfg"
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

printf 'github:\n  slug: "o/r"\nidentities:\n  ci:\n    git_name: "ci-bot[bot]"\nci:\n  provider: agent\n' > "$t/cfg"
ag_case "default context adlc/ci" "$(st success 2026-01-01T00:00:00Z)" pass
ag_case "error state" "$(st error 2026-01-01T00:00:00Z)" fail
ag_case "login without [bot] suffix matches" "$(st success 2026-01-01T00:00:00Z ci-bot)" pass
ag_case "newer foreign pending does not mask own success" '[{"context":"adlc/ci","state":"pending","created_at":"2026-03-01T00:00:00Z","creator":{"login":"mallory"}},{"context":"adlc/ci","state":"success","created_at":"2026-01-01T00:00:00Z","creator":{"login":"ci-bot[bot]"}}]' pass
ag_case "older success, newer failure" '[{"context":"adlc/ci","state":"success","created_at":"2026-01-01T00:00:00Z","creator":{"login":"ci-bot[bot]"}},{"context":"adlc/ci","state":"failure","created_at":"2026-02-01T00:00:00Z","creator":{"login":"ci-bot[bot]"}}]' fail
ag_case "null creator" '[{"context":"adlc/ci","state":"success","created_at":"2026-01-01T00:00:00Z","creator":null}]' none
: > "$t/fix/err-statuses"; ag_case "API error prints nothing" "$(st success 2026-01-01T00:00:00Z)" ""; rm "$t/fix/err-statuses"
printf 'github:\n  slug: "o/r"\nidentities:\n  tester:\n    git_name: "t-bot[bot]"\nci:\n  provider: agent\n' > "$t/cfg"
ag_case "falls back to tester identity" "$(st success 2026-01-01T00:00:00Z t-bot[bot])" pass
ag_case "tester fallback rejects ci-bot" "$(st success 2026-01-01T00:00:00Z ci-bot[bot])" none
printf 'github:\n  slug: "o/r"\nci:\n  provider: agent\n' > "$t/cfg"
ag_case "default gh user fallback" "$(st success 2026-01-01T00:00:00Z default-user)" pass
printf 'github:\n  slug: "o/r"\nci:\n  provider: agent\n  status_context: "a;b"\n' > "$t/cfg"
expect "unsafe status_context prints nothing" "" "$(run main o/r)"
printf 'github:\n  slug: "o/r"\nrole: standalone\n' > "$t/cfg"; echo '{"check_runs":[]}' > "$t/fix/runs.json"; echo "$none" > "$t/fix/status.json"
expect "no ci block defaults to github (none)" "none" "$(run main o/r)"
# Token never leaks to the environment of the caller or of children other than the gh call.
printf 'github:\n  slug: "o/r"\nci:\n  provider: github\n' > "$t/cfg"
envout=$(PATH="$t/bin:$PATH" bash -c '"$1" --role coder main o/r >/dev/null 2>&1; env | grep -c "tok-coder"' _ "$t/scripts/adlc-base-ci-state")
expect "token not exported to caller env" "0" "$envout"
rc=0; out=$(PATH="$t/bin:$PATH" "$t/scripts/adlc-base-ci-state" --role coder main o/r 2>&1 >/dev/null | grep -c "tok-coder"); expect "token not echoed to stderr" "0" "$out"

# Agent CI merged-PR tree-SHA fallback (when <ref> has no status of its own).
printf 'github:\n  slug: "o/r"\nidentities:\n  ci:\n    git_name: "ci-bot[bot]"\nci:\n  provider: agent\n  status_context: "adlc/ci"\n' > "$t/cfg"
reset_fb() {
  rm -f "$t/fix"/commit-*.json "$t/fix"/statuses-*.json "$t/fix/pulls.json" "$t/fix"/err-commit* "$t/fix"/err-pulls "$t/fix"/err-statuses-* "$t/fix/drift-note"
  : > "$t/fix/calls"
  echo "[]" > "$t/fix/statuses.json"
}
setup_fb() { # $1 ref, $2 ref_sha, $3 ref_tree, $4 pulls json, $5 head_sha, $6 head_tree, $7 head statuses json
  reset_fb
  local ref_key=${1//\//_}
  echo "{\"sha\":\"$2\",\"commit\":{\"tree\":{\"sha\":\"$3\"}}}" > "$t/fix/commit-$ref_key.json"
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
expect "agent fallback queries pulls with resolved csha (branch ref)" 1 "$(grep -Fxc 'repos/o/r/commits/sha-main/pulls' "$t/fix/calls")"
expect "agent fallback does not query pulls with branch ref" 0 "$(grep -Fc 'commits/main/pulls' "$t/fix/calls")"

pr_rel='[{"merged_at":"2026-01-01T00:00:00Z","merge_commit_sha":"sha-rel","head":{"sha":"sha-rel-head"}}]'
setup_fb release/v1 sha-rel tree-rel "$pr_rel" sha-rel-head tree-rel "$(st success 2026-01-01T00:00:00Z)"
expect "agent fallback tree-matched pass (slash branch ref)" pass "$(run release/v1 o/r)"
expect "agent fallback queries pulls with resolved csha (slash branch ref)" 1 "$(grep -Fxc 'repos/o/r/commits/sha-rel/pulls' "$t/fix/calls")"
expect "agent fallback does not query pulls with slash branch ref" 0 "$(grep -Fc 'commits/release/v1/pulls' "$t/fix/calls")"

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

# Adversarial fallback edge cases (tester): injection, multi-PR precedence, malformed JSON, short-circuit, role token & stderr drift NOTE.
# Unsafe head_sha values in pulls.json must be rejected without calling gh api for them.
for bad_sha in '../evil' '-evil' 'a/b' 'a?x=1' 'a;id' 'a..b' 'sha head'; do
  setup_fb main sha-main tree-1 "[{\"merged_at\":\"2026-01-01T00:00:00Z\",\"merge_commit_sha\":\"sha-main\",\"head\":{\"sha\":\"$bad_sha\"}}]" "" "" ""
  rc=0; out=$(run main o/r) || rc=$?
  expect "agent fallback unsafe head_sha [$bad_sha] prints none" none "$out"
  expect "agent fallback unsafe head_sha [$bad_sha] exits 0" 0 "$rc"
  hit=$(grep -Fc "commits/$bad_sha" "$t/fix/calls")
  expect "agent fallback unsafe head_sha [$bad_sha] never queried" 0 "$hit"
done

# IPC/newline smuggling in commit.tree.sha must not inject HEAD entries or bypass pulls/sanitization.
reset_fb
printf '{"sha":"sha-main","commit":{"tree":{"sha":"tree-1\\nHEAD\\t../evil"}}}\n' > "$t/fix/commit-main.json"
echo "[]" > "$t/fix/pulls.json"
rc=0; out=$(run main o/r) || rc=$?
expect "agent fallback newline in commit.tree.sha prints none" none "$out"
expect "agent fallback newline in commit.tree.sha exits 0" 0 "$rc"
expect "agent fallback newline in commit.tree.sha never queries smuggled path" 0 "$(grep -Fc '../evil' "$t/fix/calls")"

reset_fb
printf '{"sha":"sha-main","commit":{"tree":{"sha":"tree-1\\nHEAD\\tsha-head"}}}\n' > "$t/fix/commit-main.json"
echo "[]" > "$t/fix/pulls.json"
echo '{"sha":"sha-head","commit":{"tree":{"sha":"tree-1"}}}' > "$t/fix/commit-sha-head.json"
echo "$(st success 2026-01-01T00:00:00Z)" > "$t/fix/statuses-sha-head.json"
rc=0; out=$(run main o/r) || rc=$?
expect "agent fallback newline in commit.tree.sha cannot pass direct commit" none "$out"

# Multiple merged PRs with matching merge_commit_sha: fail > pending > pass; non-matching tree skipped; API error fails safe.
setup_multi_fb() { # $1 h1_tree, $2 h1_sts, $3 h2_tree, $4 h2_sts
  reset_fb
  echo '{"sha":"sha-main","commit":{"tree":{"sha":"tree-1"}}}' > "$t/fix/commit-main.json"
  echo '[{"merged_at":"2026-01-01T00:00:00Z","merge_commit_sha":"sha-main","head":{"sha":"sha-h1"}},{"merged_at":"2026-01-01T00:00:00Z","merge_commit_sha":"sha-main","head":{"sha":"sha-h2"}}]' > "$t/fix/pulls.json"
  echo "{\"sha\":\"sha-h1\",\"commit\":{\"tree\":{\"sha\":\"$1\"}}}" > "$t/fix/commit-sha-h1.json"
  echo "$2" > "$t/fix/statuses-sha-h1.json"
  echo "{\"sha\":\"sha-h2\",\"commit\":{\"tree\":{\"sha\":\"$3\"}}}" > "$t/fix/commit-sha-h2.json"
  echo "$4" > "$t/fix/statuses-sha-h2.json"
}
setup_multi_fb tree-1 "$(st success 2026-01-01T00:00:00Z)" tree-1 "$(st failure 2026-01-01T00:00:00Z)"
expect "agent fallback multi-PR pass+fail -> fail" fail "$(run main o/r)"

setup_multi_fb tree-1 "$(st success 2026-01-01T00:00:00Z)" tree-1 "$(st pending 2026-01-01T00:00:00Z)"
expect "agent fallback multi-PR pass+pending -> pending" pending "$(run main o/r)"

setup_multi_fb tree-1 "$(st pending 2026-01-01T00:00:00Z)" tree-1 "$(st success 2026-01-01T00:00:00Z)"
expect "agent fallback multi-PR pending+pass -> pending" pending "$(run main o/r)"

setup_multi_fb tree-2 "$(st failure 2026-01-01T00:00:00Z)" tree-1 "$(st success 2026-01-01T00:00:00Z)"
expect "agent fallback multi-PR non-matching fail skipped, matching pass wins" pass "$(run main o/r)"

setup_multi_fb tree-1 "$(st success 2026-01-01T00:00:00Z)" tree-1 "$(st success 2026-01-01T00:00:00Z)"
: > "$t/fix/err-commit-sha-h2"
rc=0; out=$(run main o/r) || rc=$?
expect "agent fallback multi-PR second PR API error fails safe to none" none "$out"
expect "agent fallback multi-PR second PR API error exits 0" 0 "$rc"

# Truncated / malformed / wrong-type JSON in fallback endpoints fails safe to none (exit 0).
setup_fb main sha-main tree-1 "$pr_merged" sha-head tree-1 "$(st success 2026-01-01T00:00:00Z)"
echo '{truncated' > "$t/fix/commit-main.json"
rc=0; out=$(run main o/r) || rc=$?
expect "agent fallback truncated commit JSON prints none" none "$out"
expect "agent fallback truncated commit JSON exits 0" 0 "$rc"

setup_fb main sha-main tree-1 "$pr_merged" sha-head tree-1 "$(st success 2026-01-01T00:00:00Z)"
echo '[truncated' > "$t/fix/pulls.json"
rc=0; out=$(run main o/r) || rc=$?
expect "agent fallback truncated pulls JSON prints none" none "$out"
expect "agent fallback truncated pulls JSON exits 0" 0 "$rc"

setup_fb main sha-main tree-1 '{"not":"a list"}' sha-head tree-1 "$(st success 2026-01-01T00:00:00Z)"
rc=0; out=$(run main o/r) || rc=$?
expect "agent fallback object pulls JSON prints none" none "$out"
expect "agent fallback object pulls JSON exits 0" 0 "$rc"

setup_fb main sha-main tree-1 '[{"merged_at":"   ","merge_commit_sha":"sha-main","head":{"sha":"sha-head"}},{"merged_at":true,"merge_commit_sha":"sha-main","head":{"sha":"sha-head"}},{"merged_at":"2026-01-01T00:00:00Z","merge_commit_sha":"sha-main","head":null},null]' sha-head tree-1 "$(st success 2026-01-01T00:00:00Z)"
expect "agent fallback invalid PR entries print none" none "$(run main o/r)"

setup_fb main sha-main tree-1 "$pr_merged" sha-head tree-1 "$(st success 2026-01-01T00:00:00Z)"
echo '{truncated' > "$t/fix/commit-sha-head.json"
rc=0; out=$(run main o/r) || rc=$?
expect "agent fallback truncated head commit JSON prints none" none "$out"
expect "agent fallback truncated head commit JSON exits 0" 0 "$rc"

setup_fb main sha-main tree-1 "$pr_merged" sha-head tree-1 '[truncated'
rc=0; out=$(run main o/r) || rc=$?
expect "agent fallback truncated head statuses JSON prints none" none "$out"
expect "agent fallback truncated head statuses JSON exits 0" 0 "$rc"

# Fast-forward / self-referencing head.sha == commit.sha is skipped (no redundant re-query).
setup_fb main sha-main tree-1 '[{"merged_at":"2026-01-01T00:00:00Z","merge_commit_sha":"sha-main","head":{"sha":"sha-main"}}]' "" "" ""
expect "agent fallback head.sha == commit.sha prints none" none "$(run main o/r)"
expect "agent fallback head.sha == commit.sha does not query head statuses" 0 "$(grep -Fc 'commits/sha-main/statuses' "$t/fix/calls")"

# Tree-matched error status maps to fail; newest status wins on PR head.
setup_fb main sha-main tree-1 "$pr_merged" sha-head tree-1 "$(st error 2026-01-01T00:00:00Z)"
expect "agent fallback tree-matched error maps to fail" fail "$(run main o/r)"

setup_fb main sha-main tree-1 "$pr_merged" sha-head tree-1 '[{"context":"adlc/ci","state":"success","created_at":"2026-01-01T00:00:00Z","creator":{"login":"ci-bot[bot]"}},{"context":"adlc/ci","state":"failure","created_at":"2026-02-01T00:00:00Z","creator":{"login":"ci-bot[bot]"}}]'
expect "agent fallback newest status wins on PR head" fail "$(run main o/r)"

# Direct status on <ref> short-circuits fallback (no fallback API calls made even if they would error).
setup_fb main sha-main tree-1 "$pr_merged" sha-head tree-1 "$(st failure 2026-01-01T00:00:00Z)"
echo "$(st success 2026-01-02T00:00:00Z)" > "$t/fix/statuses-main.json"
: > "$t/fix/err-commit-main"; : > "$t/fix/err-pulls"
expect "agent direct status short-circuits fallback" pass "$(run main o/r)"
expect "agent direct status makes no pulls call" 0 "$(grep -Fc '/pulls' "$t/fix/calls")"

# --role token propagates to every fallback API call, and stderr NOTE from read-default-config.sh does not pollute stdout.
setup_fb main sha-main tree-1 "$pr_merged" sha-head tree-1 "$(st success 2026-01-01T00:00:00Z)"
: > "$t/fix/tokens"; : > "$t/fix/drift-note"
out=$(run --role coder main o/r)
expect "agent fallback with --role and drift NOTE prints exact pass" pass "$out"
expect "agent fallback propagates --role token to all calls" "tok-coder" "$(sort -u "$t/fix/tokens" | tr '\n' ' ' | sed 's/ $//')"

# Unsafe commit.sha in commits/$ref must fail safe to none without querying /pulls.
for bad_csha in '../evil' '-evil' 'a/b' 'a..b' 'sha main'; do
  setup_fb main "$bad_csha" tree-1 "$pr_merged" sha-head tree-1 "$(st success 2026-01-01T00:00:00Z)"
  rc=0; out=$(run main o/r) || rc=$?
  expect "agent fallback unsafe csha [$bad_csha] prints none" none "$out"
  expect "agent fallback unsafe csha [$bad_csha] exits 0" 0 "$rc"
  expect "agent fallback unsafe csha [$bad_csha] never queries pulls" 0 "$(grep -Fc '/pulls' "$t/fix/calls")"
done

# Adversarial two-stage csha/ctree resolution edge cases (tester).
# Nested multi-slash branch ref: happy path + call ordering + failure paths.
pr_deep='[{"merged_at":"2026-01-01T00:00:00Z","merge_commit_sha":"sha-deep","head":{"sha":"sha-deep-head"}}]'
setup_fb release/2026/v1 sha-deep tree-deep "$pr_deep" sha-deep-head tree-deep "$(st success 2026-01-01T00:00:00Z)"
expect "agent fallback nested slash branch pass" pass "$(run release/2026/v1 o/r)"
expect "agent fallback nested slash queries pulls with csha" 1 "$(grep -Fxc 'repos/o/r/commits/sha-deep/pulls' "$t/fix/calls")"
expect "agent fallback nested slash never queries pulls with ref" 0 "$(grep -Fc 'commits/release/2026/v1/pulls' "$t/fix/calls")"
c_line=$(grep -Fxn 'repos/o/r/commits/release/2026/v1' "$t/fix/calls" | cut -d: -f1)
p_line=$(grep -Fxn 'repos/o/r/commits/sha-deep/pulls' "$t/fix/calls" | cut -d: -f1)
expect "agent fallback resolves commit before querying pulls" 1 "$([ -n "$c_line" ] && [ -n "$p_line" ] && [ "$c_line" -lt "$p_line" ] && echo 1 || echo 0)"

setup_fb release/2026/v1 sha-deep tree-deep "$pr_deep" sha-deep-head tree-deep "$(st success 2026-01-01T00:00:00Z)"
: > "$t/fix/err-pulls"
rc=0; out=$(run release/2026/v1 o/r) || rc=$?
expect "agent fallback nested slash pulls error prints none" none "$out"
expect "agent fallback nested slash pulls error exits 0" 0 "$rc"

setup_fb release/2026/v1 sha-deep tree-deep "$pr_deep" sha-deep-head tree-deep "$(st success 2026-01-01T00:00:00Z)"
: > "$t/fix/err-commit-release_2026_v1"
rc=0; out=$(run release/2026/v1 o/r) || rc=$?
expect "agent fallback nested slash commit error prints none" none "$out"
expect "agent fallback nested slash commit error exits 0" 0 "$rc"
expect "agent fallback nested slash commit error never queries pulls" 0 "$(grep -Fc '/pulls' "$t/fix/calls")"

# Ref-advance / csha != merge_commit_sha on slash branch fails safe without querying head.sha.
pr_stale='[{"merged_at":"2026-01-01T00:00:00Z","merge_commit_sha":"sha-rel-old","head":{"sha":"sha-rel-head"}}]'
setup_fb release/v1 sha-rel-new tree-rel "$pr_stale" sha-rel-head tree-rel "$(st success 2026-01-01T00:00:00Z)"
rc=0; out=$(run release/v1 o/r) || rc=$?
expect "agent fallback slash branch csha != merge_commit_sha prints none" none "$out"
expect "agent fallback slash branch csha != merge_commit_sha exits 0" 0 "$rc"
expect "agent fallback slash branch csha != merge_commit_sha queries csha pulls" 1 "$(grep -Fxc 'repos/o/r/commits/sha-rel-new/pulls' "$t/fix/calls")"
expect "agent fallback slash branch csha != merge_commit_sha skips head query" 0 "$(grep -Fc 'commits/sha-rel-head' "$t/fix/calls")"

# Newline/tab/metacharacter injection and non-string/wrong-shape commit payloads fail safe before /pulls.
for raw_commit in \
  '{"sha":"sha-main\n","commit":{"tree":{"sha":"tree-1"}}}' \
  '{"sha":"sha-main\ttree-1","commit":{"tree":{"sha":"tree-1"}}}' \
  '{"sha":"sha-main?x=1","commit":{"tree":{"sha":"tree-1"}}}' \
  '{"sha":"sha-main;id","commit":{"tree":{"sha":"tree-1"}}}' \
  '{"sha":"sha-main","commit":{"tree":{"sha":"tree-1\n"}}}' \
  '{"sha":"sha-main","commit":{"tree":{"sha":"tree-1\textra"}}}' \
  '{"sha":"sha-main","commit":{"tree":{"sha":"../evil"}}}' \
  '{"sha":123,"commit":{"tree":{"sha":"tree-1"}}}' \
  '{"sha":null,"commit":{"tree":{"sha":"tree-1"}}}' \
  '{"sha":"","commit":{"tree":{"sha":"tree-1"}}}' \
  '{"sha":"sha-main","commit":{"tree":{"sha":123}}}' \
  '{"sha":"sha-main","commit":{"tree":{"sha":null}}}' \
  '{"sha":"sha-main","commit":{"tree":{"sha":""}}}' \
  '{"sha":"sha-main","commit":"not-a-dict"}' \
  '[]'; do
  setup_fb main sha-main tree-1 "$pr_merged" sha-head tree-1 "$(st success 2026-01-01T00:00:00Z)"
  printf '%s\n' "$raw_commit" > "$t/fix/commit-main.json"
  rc=0; out=$(run main o/r) || rc=$?
  expect "agent fallback invalid commit payload [$raw_commit] prints none" none "$out"
  expect "agent fallback invalid commit payload [$raw_commit] exits 0" 0 "$rc"
  expect "agent fallback invalid commit payload [$raw_commit] never queries pulls" 0 "$(grep -Fc '/pulls' "$t/fix/calls")"
done

# Non-list JSON (null) from commits/$csha/pulls fails safe without querying head commits.
setup_fb main sha-main tree-1 'null' sha-head tree-1 "$(st success 2026-01-01T00:00:00Z)"
rc=0; out=$(run main o/r) || rc=$?
expect "agent fallback null pulls JSON prints none" none "$out"
expect "agent fallback null pulls JSON exits 0" 0 "$rc"
expect "agent fallback null pulls JSON skips head query" 0 "$(grep -Fc 'commits/sha-head' "$t/fix/calls")"

# The slug argument must match the configured github.slug (case-insensitively), checked before any gh call.
echo '{"check_runs":[]}' > "$t/fix/runs.json"; echo "$none" > "$t/fix/status.json"
slug_cfg() { printf "$1"'ci:\n  provider: github\n' > "$t/cfg"; : > "$t/fix/calls"; }
slug_cfg 'github:\n  slug: "o/r"\n'
expect "slug match" none "$(run main o/r)"
expect "slug case-only difference matches" none "$(run main O/R)"
for case in mismatch missing; do
  if [ $case = mismatch ]; then slug_cfg 'github:\n  slug: "o/r"\n'; else slug_cfg 'github:\n  owner: "o"\n'; fi
  rc=0; out=$(run main other/repo) || rc=$?
  expect "slug $case exits non-zero" 1 "$([ "$rc" -ne 0 ] && echo 1 || echo 0)"
  expect "slug $case prints nothing on stdout" "" "$out"
  expect "slug $case makes no gh call" "" "$(cat "$t/fix/calls")"
done
slug_cfg 'github:\n  slug: "o/r"\n'
err=$(PATH="$t/bin:$PATH" "$t/scripts/adlc-base-ci-state" main other/repo 2>&1 >/dev/null)
expect "slug mismatch message names both" 1 "$([[ $err == *other/repo* && $err == *o/r* ]] && echo 1 || echo 0)"

# Adversarial slug check (tester): value styles, same-named keys elsewhere, near-matches, agent provider, --role.
echo '[]' > "$t/fix/statuses.json"
for body in '  slug: o/r\n' "  slug: 'o/r' # other/repo\\n" '  slug: "o/r"   # other/repo\n' \
  '# slug: other/repo\n  # slug: other/repo\n  slug: o/r # c\n'; do
  for block in 'project_repo:\n  slug: "other/repo"\ngithub: # c\n'"$body" 'github:\n'"$body"'project_repo:\n  slug: "other/repo"\n'; do
    slug_cfg "$block"
    expect "slug value [$block] matches" none "$(run main o/r)"
    expect "slug value [$block] rejects other block's slug" "" "$(run main other/repo)"
  done
done
slug_cfg 'github:\n  owner: "o"\nproject_repo:\n  slug: "o/r"\n'
expect "slug only in another block is missing" "" "$(run main o/r)"
expect "slug only in another block makes no gh call" "" "$(cat "$t/fix/calls")"
cp "$t/bin/adlc-bot-token" "$t/token.bak"
printf '#!/bin/sh\necho ran >> "$T_FIX/token-ran"\necho "tok-$1"\n' > "$t/bin/adlc-bot-token"
printf 'github:\n  slug: "o/r"\nci:\n  provider: agent\n' > "$t/cfg"; : > "$t/fix/calls"; rm -f "$t/fix/token-ran"
for near in o/rr o/r-x o/r.git o/x oo/r x/r; do
  rc=0; err=$(PATH="$t/bin:$PATH" "$t/scripts/adlc-base-ci-state" --role coder main "$near" 2>&1 >"$t/fix/out") || rc=$?
  expect "slug near-match $near (agent, --role) exits 1" 1 "$rc"
  expect "slug near-match $near prints nothing on stdout" "" "$(cat "$t/fix/out")"
  expect "slug near-match $near names both slugs" 1 "$([[ $err == *"slug $near "*"github.slug o/r:"* ]] && echo 1 || echo 0)"
done
expect "slug mismatch makes no gh call (agent)" "" "$(cat "$t/fix/calls")"
expect "slug mismatch never runs the token command" 0 "$([ -e "$t/fix/token-ran" ] && echo 1 || echo 0)"
cp "$t/token.bak" "$t/bin/adlc-bot-token"

exit $fail
