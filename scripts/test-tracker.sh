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
 "labels": [{"name": "story"}, {"name": "priority:high"}], "body": "Body\n\n## Acceptance criteria\n\n- it works\n\n## References\nx\n"}
J
echo '[{"number": 3, "title": "PRD-001: x", "state": "CLOSED", "url": "u", "body": "b"}]' > "$WORK/list.json"

t() { CASES=$((CASES + 1)); NAME="$1"; : > "$GH_LOG"; rm -f "$WORK/parent.json"; }
# A repo whose origin/main holds .cuevik/config.json ($1, or none): tracker.sh reads the tracker kind there.
repo_with() {
  rm -rf "$WORK/repo"; git init -q "$WORK/repo"
  git -C "$WORK/repo" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m init
  if [ -n "$1" ]; then
    mkdir -p "$WORK/repo/.cuevik"; printf '%s\n' "$1" > "$WORK/repo/.cuevik/config.json"
    git -C "$WORK/repo" add -A; git -C "$WORK/repo" -c user.name=t -c user.email=t@example.com commit -q -m config
  fi
  git -C "$WORK/repo" update-ref refs/remotes/origin/main HEAD
  git -C "$WORK/repo" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main   # main is its default branch
}
# A repo whose origin's default branch is develop and holds the config ($1); main holds none.
repo_develop() {
  rm -rf "$WORK/repo" "$WORK/origin.git"
  git init -q --bare -b develop "$WORK/origin.git"; git init -q -b main "$WORK/repo"
  g() { git -C "$WORK/repo" -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false "$@"; }
  g commit -q --allow-empty -m init
  local url="$WORK/origin.git"; command -v cygpath >/dev/null && url="$(cygpath -m "$url")"
  g remote add origin "$url"; g push -q origin main
  mkdir -p "$WORK/repo/.cuevik"; printf '%s
' "$1" > "$WORK/repo/.cuevik/config.json"
  g checkout -q -b develop; g add -A; g commit -q -m config; g push -q origin develop 2>/dev/null
}
repo_with ""
run() { OUT="$(cd "$WORK/repo" && bash "$SCRIPT" "$@" 2>&1)"; CODE=$?; }
fail() { FAILED=$((FAILED + 1)); printf 'FAIL  %s\n      %s\n' "$NAME" "$1"; printf '%s\n' "$OUT" | sed 's/^/      | /'; }
has() { case "$OUT" in *"$1"*) ;; *) fail "expected output: $1" ;; esac; }
called() { grep -qxF -- "$1" "$GH_LOG" || { fail "expected gh call: $1"; sed 's/^/      > /' "$GH_LOG"; }; }
code() { [ "$CODE" -eq "$1" ] || fail "expected exit $1, got $CODE"; }

t "view: normalised JSON"; run view "#7"; code 0
has '"id":7'; has '"type":"story"'; has '"state":"open"'; has '"labels":["story","priority:high"]'; has '"acceptanceCriteria":"- it works"'
t "view: acceptance criteria heading from config"; repo_with '{"tracker": {"kind": "github", "fields": {"acceptanceCriteria": "References"}}}'; run view 7; code 0; has '"acceptanceCriteria":"x"'; repo_with ""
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

# ---- Azure Boards ---------------------------------------------------------------------------------
# The stub az logs its calls to $AZ_LOG and answers from $GH_DIR/wi-<id>.json and $GH_DIR/query.json.
cat > "$WORK/bin/az" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$AZ_LOG"
case "$1 $2 $3" in
  "extension show --name") [ -z "$AZ_NO_EXT" ] ;;
  "account show ") [ -z "$AZ_NO_LOGIN" ] ;;
  "boards work-item show") id="$5"; [ -f "$GH_DIR/wi-$id.json" ] || { echo "ERROR: TF401232: Work item $id does not exist" >&2; exit 1; }; cat "$GH_DIR/wi-$id.json" ;;
  "boards query --org") cat "$GH_DIR/query.json" ;;
  "boards work-item create") echo '{"id": 555}' ;;
  "boards work-item update" | "boards work-item relation") ;;
  "devops invoke --org")   # the JSON Patch, for the tests to read
    prev=""; for a in "$@"; do [ "$prev" = "--in-file" ] && cp "$a" "$GH_DIR/patch.json"; prev="$a"; done ;;
  *) echo "stub az: unexpected call: $*" >&2; exit 64 ;;
esac
STUB
chmod +x "$WORK/bin/az"; export AZ_LOG="$WORK/azlog"
ADO='{"schemaVersion": 7, "tracker": {"kind": "azure-devops", "organization": "https://dev.azure.com/contoso/", "project": "Fabrikam Web",
  "workItemTypes": {"story": "Product Story"}, "states": {"done": ["Shipped"], "removed": ["Dropped"]},
  "fields": {"storyPoints": "Custom.Points"}}}'
cat > "$WORK/wi-123.json" <<'J'
{"id": 123, "fields": {"System.WorkItemType": "Product Story", "System.Title": "Pay by card", "System.State": "Active",
 "System.Tags": "web; checkout", "System.Description": "<div>As a buyer</div>", "System.AreaPath": "Fabrikam Web\\Pay",
 "System.IterationPath": "Fabrikam Web\\Sprint 4", "System.Parent": 100,
 "Microsoft.VSTS.Common.AcceptanceCriteria": "<ul><li>card works</li></ul>", "Custom.Points": 5}}
J
echo '{"id": 100, "fields": {"System.WorkItemType": "Epic", "System.Title": "Payments", "System.State": "Dropped"}}' > "$WORK/wi-100.json"
echo '[{"id": 123, "fields": {"System.WorkItemType": "Product Story", "System.Title": "Pay by card", "System.State": "Shipped"}}, {"id": 124, "fields": {"System.Title": "x", "System.State": "New"}}]' > "$WORK/query.json"
ta() { t "$1"; : > "$AZ_LOG"; unset AZ_NO_EXT AZ_NO_LOGIN; }

ta "kind: github without a tracker key"; repo_with '{"schemaVersion": 6}'; run kind; code 0; has "github"
repo_with "$ADO"
ta "kind: azure-devops"; run kind; code 0; has "azure-devops"
ta "ado view: normalised, custom type, state and field names"; run view AB#123; code 0
has '"type":"Product Story"'; has '"state":"open"'; has '"rawState":"Active"'; has '"labels":["story","web","checkout"]'
has '"acceptanceCriteria":"<ul><li>card works</li></ul>"'; has '"storyPoints":5'; has '"parent":{"id":100,"type":"Epic"}'
has '"url":"https://dev.azure.com/contoso/Fabrikam%20Web/_workitems/edit/123"'
grep -q -- "--org https://dev.azure.com/contoso " "$AZ_LOG" || fail "organization not trimmed of its slash"
ta "ado field headline: a removed state is closed, not planned"; run field 100 headline; code 0; has $'100\037Payments\037CLOSED\037NOT_PLANNED\037'
ta "ado field labels"; run field 123 labels; has "story,web,checkout"
ta "ado field body is the HTML description"; run field 123 body; has "<div>As a buyer</div>"
ta "ado parent"; run parent 123; code 0; has "100"
ta "ado missing item"; run view 999; code 1; has "TF401232"
ta "ado query: WIQL with mapped type, area and open states"; run query --type story --state open --area 'Fabrikam Web\Pay' --limit 1; code 0; has "[123]"
grep -qF "[System.WorkItemType] = 'Product Story' AND [System.AreaPath] UNDER 'Fabrikam Web\Pay' AND [System.State] NOT IN ('Shipped', 'Dropped')" "$AZ_LOG" || fail "unexpected WIQL: $(cat "$AZ_LOG")"
grep -q -- "--project Fabrikam Web" "$AZ_LOG" || fail "project not passed"
ta "ado query --tag"; run query --tag initiation --state all; code 0
grep -qF "[System.TeamProject] = 'Fabrikam Web' AND [System.Tags] CONTAINS 'initiation' ORDER BY" "$AZ_LOG" || fail "unexpected WIQL: $(cat "$AZ_LOG")"
ta "ado list: normalised"; run list --label story --state all; code 0; has '"id":123,"title":"Pay by card","state":"closed"'
# ---- Azure Boards writes
printf 'As a buyer I pay by card.\n\n## Acceptance criteria\n\n- card works\n' > "$WORK/story.md"
patch() { jq -c "$1" "$WORK/patch.json" 2>/dev/null; }
pis() { [ "$(patch "$1")" = "$2" ] || fail "patch $1: expected $2, got $(patch "$1")"; }
azcalled() { grep -qF -- "$1" "$AZ_LOG" || { fail "expected az call: $1"; sed 's/^/      > /' "$AZ_LOG"; }; }
ta "ado create: type from the role label, tags, priority, Markdown description and criteria"; rm -f "$WORK/patch.json"
run create --title "PRD-001: Pay (Must)" --body-file "$WORK/story.md" --label story --label priority:must; code 0
has "https://dev.azure.com/contoso/Fabrikam%20Web/_workitems/edit/555"
azcalled "boards work-item create --org https://dev.azure.com/contoso --project Fabrikam Web --type Product Story --title PRD-001: Pay (Must) --output json"
azcalled "devops invoke --org https://dev.azure.com/contoso --area wit --resource workitems --route-parameters id=555 --http-method PATCH --media-type application/json-patch+json"
pis '[.[] | select(.path == "/fields/System.Tags") | .value]' '["priority:must"]'
pis '[.[] | select(.path == "/fields/Microsoft.VSTS.Common.Priority") | .value]' '[1]'
pis '[.[] | select(.path == "/fields/System.Description") | .value]' '["As a buyer I pay by card."]'
pis '[.[] | select(.path == "/fields/Microsoft.VSTS.Common.AcceptanceCriteria") | .value]' '["- card works"]'
pis '[.[] | select(.path | startswith("/multilineFieldsFormat/")) | .value] | unique' '["Markdown"]'
pis '[.[] | select(.path == "/fields/System.Title")] | length' '0'
ta "ado create: --type takes a type name"; run create --title "INIT-01: Concept" --body-file "$WORK/story.md" --label initiation --type Task; code 0
azcalled "--type Task --title INIT-01: Concept"; pis '[.[] | select(.path == "/fields/System.Tags") | .value]' '["initiation"]'
ta "ado create: no type and no role label is a story"; run create --title t --body-file "$WORK/story.md" --label idea; code 0
azcalled "--type Product Story --title t"; pis '[.[] | select(.path == "/fields/System.Tags") | .value]' '["idea"]'
ta "ado edit: tags merged with the item's, removed ones dropped, type changed"; rm -f "$WORK/patch.json"
run edit 123 --add-label shaping --remove-label web --type bug; code 0
pis '[.[] | select(.path == "/fields/System.Tags") | .value]' '["checkout; shaping"]'
pis '[.[] | select(.path == "/fields/System.WorkItemType") | .value]' '["Bug"]'
ta "ado edit: nothing to change makes no call"; rm -f "$WORK/patch.json"; run edit 123 --add-label web; code 0
grep -q "devops invoke" "$AZ_LOG" && fail "expected no patch call"
ta "ado comment"; run comment AB#123 --body "Plan changed"; code 0; azcalled "boards work-item update --org https://dev.azure.com/contoso --id 123 --discussion Plan changed --output none"
ta "ado close completed: first done state"; run close 123 --reason completed; code 0; azcalled "--id 123 --state Shipped --output none"
ta "ado close not planned, with a comment"; run close 123 --reason "not planned" --comment why; code 0; azcalled "--id 123 --state Dropped --output none --discussion why"
ta "ado link --parent"; run link 123 --parent 100; code 0; azcalled "boards work-item relation add --org https://dev.azure.com/contoso --id 123 --relation-type parent --target-id 100 --output none"
ta "ado link --parent --replace: the old parent goes first"; run link 123 --parent 101 --replace; code 0
azcalled "relation remove --org https://dev.azure.com/contoso --id 123 --relation-type parent --target-id 100 --output none --yes"; azcalled "relation add --org https://dev.azure.com/contoso --id 123 --relation-type parent --target-id 101"
ta "ado link --blocked-by: a predecessor"; run link 123 --blocked-by AB#100; code 0; azcalled "--relation-type predecessor --target-id 100"
ta "ado auth: ok"; run auth; code 0
ta "ado auth: no extension"; AZ_NO_EXT=1 run auth; code 1; has "az extension add --name azure-devops"
ta "ado auth: not signed in"; AZ_NO_LOGIN=1 run auth; code 1; has "az login"
ta "ado auth: a PAT is enough"; AZ_NO_LOGIN=1 AZURE_DEVOPS_EXT_PAT=x run auth; code 0
ta "ado without organization"; repo_with '{"tracker": {"kind": "azure-devops"}}'; run view 1; code 1; has "organization and tracker.project are required"
ta "CUEVIK_CONFIG wins over main"; repo_with ""; printf '%s' "$ADO" > "$WORK/cfg.json"; CUEVIK_CONFIG="$WORK/cfg.json" run kind; has "azure-devops"
ta "CUEVIK_CONFIG unreadable"; CUEVIK_CONFIG="$WORK/none.json" run kind; code 1; has "could not be read"
ta "unknown kind"; repo_with '{"tracker": {"kind": "jira"}}'; run view 1; code 1; has "not supported"
ta "github: query is not supported (exit 3)"; repo_with ""; run query; code 3

t "kind: the config is read from the default branch, here develop"
repo_develop '{"tracker": {"kind": "azure-devops", "organization": "https://dev.azure.com/contoso", "project": "Fabrikam"}}'
run kind; code 0; has "azure-devops"
t "kind: default branch unknown stops, it never assumes main"
repo_with ""; git -C "$WORK/repo" symbolic-ref --delete refs/remotes/origin/HEAD 2>/dev/null
run kind; code 1; has "the default branch of origin was not found"
repo_with ""

if [ "$FAILED" -gt 0 ]; then echo "tracker tests: $FAILED expectations failed in $CASES cases"; exit 1; fi
echo "tracker tests passed ($CASES cases)"
