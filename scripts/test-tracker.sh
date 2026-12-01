#!/usr/bin/env bash
# Tests for contracts/tracker/tracker.sh: each operation runs the GitHub command tracker.md names.
# Needs: jq (the stub runs the script's own --jq expression through it). Run: bash scripts/test-tracker.sh
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/contracts/tracker/tracker.sh"
command -v jq >/dev/null || { echo "jq is needed to run these tests"; exit 1; }
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
FAILED=0; CASES=0
mkdir -p "$WORK/bin"
# The stub logs each call's arguments to $GH_LOG and answers views, lists and REST reads from fixtures.
cat > "$WORK/bin/gh" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$GH_LOG"
EXPR=""; prev=""
for a in "$@"; do [ "$prev" = "--jq" ] && EXPR="$a"; prev="$a"; done
emit() { if [ -n "$EXPR" ]; then jq -crb "$EXPR"; else cat; fi; }
case "$1 $2" in
  "repo view") echo '{"nameWithOwner":"test-owner/test-repo"}' | emit ;;
  "issue view") emit < "$GH_DIR/issue.json" ;;
  "issue list") emit < "$GH_DIR/list.json" ;;
  "api repos/test-owner/test-repo/issues/7/parent") [ -f "$GH_DIR/parent.json" ] || { echo "HTTP 404" >&2; exit 1; }; emit < "$GH_DIR/parent.json" ;;
  "api repos/test-owner/test-repo/issues/"*) echo '{"id": 9001}' | emit ;;
esac
exit 0
STUB
chmod +x "$WORK/bin/gh"; export PATH="$WORK/bin:$PATH" GH_DIR="$WORK" GH_LOG="$WORK/log"
cat > "$WORK/issue.json" <<'J'
{"number": 7, "title": "A story", "state": "OPEN", "stateReason": null, "url": "https://github.com/test-owner/test-repo/issues/7",
 "labels": [{"name": "story"}, {"name": "priority:high"}], "body": "Body\n"}
J
echo '[{"number": 3, "title": "PRD-001: x", "state": "CLOSED", "url": "u", "body": "b"}]' > "$WORK/list.json"

t() { CASES=$((CASES + 1)); NAME="$1"; : > "$GH_LOG"; rm -f "$WORK/parent.json"; }
run() { OUT="$(bash "$SCRIPT" "$@" 2>&1)"; CODE=$?; }
fail() { FAILED=$((FAILED + 1)); printf 'FAIL  %s\n      %s\n' "$NAME" "$1"; printf '%s\n' "$OUT" | sed 's/^/      | /'; }
has() { case "$OUT" in *"$1"*) ;; *) fail "expected output: $1" ;; esac; }
called() { grep -qxF -- "$1" "$GH_LOG" || { fail "expected gh call: $1"; sed 's/^/      > /' "$GH_LOG"; }; }
code() { [ "$CODE" -eq "$1" ] || fail "expected exit $1, got $CODE"; }

t "view: normalised JSON"; run view "#7"; code 0
has '"id":7'; has '"state":"open"'; has '"labels":["story","priority:high"]'
t "field headline: joined by the unit separator"; run field 7 headline; code 0; has $'7\037A story\037OPEN\037-\037https://'
t "field labels"; run field 7 labels; code 0; has "story,priority:high"
t "field body"; run field https://github.com/test-owner/test-repo/issues/7 body; code 0; has "Body"
t "list: normalised"; run list --label story --state all; code 0; has '"id":3'; has '"state":"closed"'
t "create passes its flags"; run create --label idea --title T --body-file f; code 0; called "issue create --label idea --title T --body-file f"
t "edit"; run edit "#7" --add-label story; code 0; called "issue edit 7 --add-label story"
t "comment"; run comment 7 --body hi; code 0; called "issue comment 7 --body hi"
t "close"; run close 7 --reason "not planned" --comment why; code 0; called "issue close 7 --reason not planned --comment why"
t "parent: none"; run parent 7; code 0; [ -z "$OUT" ] || fail "expected no output"
t "parent: one"; echo '{"number": 2}' > "$WORK/parent.json"; run parent 7; code 0; has "2"
t "link --parent"; run link 7 --parent 2; code 0; called "api -X POST repos/test-owner/test-repo/issues/2/sub_issues -F sub_issue_id=9001 --silent"
t "link --parent --replace"; run link 7 --parent 2 --replace; code 0; called "api -X POST repos/test-owner/test-repo/issues/2/sub_issues -F sub_issue_id=9001 -F replace_parent=true --silent"
t "link --blocked-by"; run link 7 --blocked-by 3; code 0; called "api -X POST repos/test-owner/test-repo/issues/7/dependencies/blocked_by -F issue_id=9001 --silent"
t "bad id"; run view abc; code 2
t "bad linked id"; run link 7 --parent x; code 2
t "unknown operation"; run frobnicate; code 2

if [ "$FAILED" -gt 0 ]; then echo "tracker tests: $FAILED expectations failed in $CASES cases"; exit 1; fi
echo "tracker tests passed ($CASES cases)"
