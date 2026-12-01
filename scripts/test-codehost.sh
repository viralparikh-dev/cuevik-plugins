#!/usr/bin/env bash
# Tests for contracts/codehost/codehost.sh: each operation runs the GitHub command codehost.md names
# and writes the output it promises. Needs: jq. Run: bash scripts/test-codehost.sh
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/contracts/codehost/codehost.sh"
command -v jq >/dev/null || { echo "jq is needed to run these tests"; exit 1; }
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
FAILED=0; CASES=0
mkdir -p "$WORK/bin"
cat > "$WORK/bin/gh" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$GH_LOG"
EXPR=""; prev=""
for a in "$@"; do [ "$prev" = "--jq" ] && EXPR="$a"; prev="$a"; done
emit() { if [ -n "$EXPR" ]; then jq -crb "$EXPR"; else cat; fi; }
case "$1 $2" in
  "auth status") [ -z "$GH_NO_AUTH" ] ;;
  "repo view") echo '{"name":"test-repo","nameWithOwner":"test-owner/test-repo"}' | emit ;;
  "pr list") emit < "$GH_DIR/prs.json" ;;
  "pr view") emit < "$GH_DIR/pr.json" ;;
  "api repos/test-owner/test-repo/rules/branches/main") emit < "$GH_DIR/rules.json" ;;
esac
STUB
chmod +x "$WORK/bin/gh"; export PATH="$WORK/bin:$PATH" GH_DIR="$WORK" GH_LOG="$WORK/log"
cat > "$WORK/prs.json" <<'J'
[{"number": 5, "state": "MERGED", "title": "docs: a | b", "mergedAt": "2026-11-02T10:00:00Z", "createdAt": "2026-11-01T10:00:00Z",
  "headRefOid": "abc", "headRefName": "ship/41-x/01-brainstorm", "baseRefName": "ship/41-x/issue"},
 {"number": 6, "state": "OPEN", "title": "t", "mergedAt": null, "createdAt": "2026-11-03T10:00:00Z",
  "headRefOid": "", "headRefName": "ship/41-x/04-plan-intent", "baseRefName": "ship/41-x/issue"}]
J
echo '{"state": "MERGED", "baseRefName": "main", "headRefOid": "def", "body": "x <!-- cuevik-ship:ratified --> y"}' > "$WORK/pr.json"
cat > "$WORK/rules.json" <<'J'
[{"type": "pull_request", "parameters": {"required_approving_review_count": 1}},
 {"type": "required_status_checks", "parameters": {"required_status_checks": [{"context": "checks"}, {"context": "checks"}]}},
 {"type": "non_fast_forward"}]
J

t() { CASES=$((CASES + 1)); NAME="$1"; : > "$GH_LOG"; unset GH_NO_AUTH; }
run() { OUT="$(bash "$SCRIPT" "$@" 2>&1)"; CODE=$?; }
fail() { FAILED=$((FAILED + 1)); printf 'FAIL  %s\n      %s\n' "$NAME" "$1"; printf '%s\n' "$OUT" | sed 's/^/      | /'; }
has() { case "$OUT" in *"$1"*) ;; *) fail "expected output: $1" ;; esac; }
code() { [ "$CODE" -eq "$1" ] || fail "expected exit $1, got $CODE"; }

t "auth: signed in"; run auth; code 0
t "auth: signed out"; GH_NO_AUTH=1 run auth; code 1
t "repo name"; run repo name; code 0; has "test-repo"
t "repo full"; run repo full; code 0; has "test-owner/test-repo"
t "permalink"; run permalink abc docs/x.md; code 0; has "https://github.com/test-owner/test-repo/blob/abc/docs/x.md"
t "pr list: merged date, title last"; run pr list --state all
code 0; has $'MERGED\t5\t2026-11-02T10:00:00Z\tabc\tship/41-x/01-brainstorm\tship/41-x/issue\tdocs: a | b'
t "pr list: empty field is -"; run pr list; has $'OPEN\t6\t2026-11-03T10:00:00Z\t-\tship/41-x/04-plan-intent'
t "pr list: passes its flags"; run pr list --head h --base b --state all --limit 30
grep -q -- "^pr list --head h --base b --state all --limit 30 --json" "$GH_LOG" || fail "flags not passed"
t "pr view"; run pr view 7; code 0; has $'MERGED\tmain\tdef'
t "pr body"; run pr body 7; code 0; has "<!-- cuevik-ship:ratified -->"
t "pr view: bad number"; run pr view x; code 2
t "branch-policy"; run branch-policy main; code 0
has '"requiredReviewers":1'; has '"requiredChecks":["checks"]'; has '"linearHistory":false'; has '"allowForcePush":false'
t "unknown operation"; run frobnicate; code 2

if [ "$FAILED" -gt 0 ]; then echo "codehost tests: $FAILED expectations failed in $CASES cases"; exit 1; fi
echo "codehost tests passed ($CASES cases)"
