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
# A repo whose origin/main holds .cuevik/config.json ($1, or none): codehost.sh reads codeHost.kind there.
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

# ---- Azure Repos ------------------------------------------------------------------------------------
cat > "$WORK/bin/az" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$AZ_LOG"
case "$1 $2 $3" in
  "extension show --name") exit 0 ;;
  "account show ") [ -z "$AZ_NO_LOGIN" ]; exit $? ;;
  "repos pr list") cat "$GH_DIR/az-prs.json" ;;
  "repos pr show") cat "$GH_DIR/az-pr.json" ;;
  "repos pr create") echo '{"pullRequestId": 77}' ;;
  "repos show --repository")
    [ -z "$AZ_NO_REPO" ] || { echo "TF401019: The Git repository with name or identifier x does not exist or you do not have permissions." >&2; exit 1; }
    [ -z "$AZ_DENIED" ] || { echo "ERROR: Access denied" >&2; exit 1; }
    cat "$GH_DIR/az-repo.json" 2>/dev/null || echo '{"id": "r-1"}' ;;
  "repos create --name") echo '{"id": "r-2", "remoteUrl": "https://contoso@dev.azure.com/contoso/Fabrikam%20Web/_git/fabrikam%20web"}' ;;
  "repos update --repository") ;;
  "repos policy list") cat "$GH_DIR/az-policies.json" ;;
  "repos policy build") echo '{"id": 41}' ;;
  "repos policy delete") ;;
  "repos pr policy") echo '[{"status": "rejected", "configuration": {"type": {"displayName": "Build"}, "settings": {"displayName": "init-order"}}}, {"status": "approved", "configuration": {"type": {"displayName": "Work item linking"}, "settings": {}}}]' ;;
  "pipelines list --name") if [ -n "$AZ_PIPELINE" ]; then echo '[{"id": 9}]'; else echo '[]'; fi ;;
  "pipelines create --name") echo '{"id": 12}' ;;
  *) echo "stub az: unexpected call: $*" >&2; exit 64 ;;
esac
STUB
chmod +x "$WORK/bin/az"; export AZ_LOG="$WORK/azlog"
cat > "$WORK/az-prs.json" <<'J'
[{"pullRequestId": 5, "status": "completed", "title": "docs: intent for AB#123", "creationDate": "2026-11-01T10:00:00Z", "closedDate": "2026-11-02T10:00:00Z",
  "lastMergeSourceCommit": {"commitId": "abc"}, "sourceRefName": "refs/heads/ship/123-pay/04-plan-intent", "targetRefName": "refs/heads/ship/123-pay/issue"},
 {"pullRequestId": 6, "status": "active", "title": "t", "creationDate": "2026-11-03T10:00:00Z", "closedDate": null,
  "sourceRefName": "refs/heads/ship/123-pay/05-design-spec", "targetRefName": "refs/heads/ship/123-pay/issue"}]
J
echo '{"pullRequestId": 5, "status": "abandoned", "targetRefName": "refs/heads/main", "lastMergeSourceCommit": {"commitId": "def"}, "description": "x <!-- cuevik-ship:ratified --> y", "sourceRefName": "refs/heads/a", "title": "t"}' > "$WORK/az-pr.json"
cat > "$WORK/az-policies.json" <<'J'
[{"isEnabled": true, "isBlocking": true, "type": {"displayName": "Minimum number of reviewers"}, "settings": {"minimumApproverCount": 2}},
 {"isEnabled": true, "isBlocking": true, "type": {"displayName": "Build"}, "settings": {"displayName": "ci", "buildDefinitionId": 4}},
 {"isEnabled": true, "isBlocking": true, "type": {"displayName": "Require a merge strategy"}, "settings": {"allowSquash": true, "allowNoFastForward": false, "allowRebaseMerge": false}},
 {"isEnabled": false, "isBlocking": true, "type": {"displayName": "Build"}, "settings": {"displayName": "off"}}]
J
ADO='{"codeHost": {"kind": "azure-devops", "organization": "https://dev.azure.com/contoso/", "project": "Fabrikam Web", "repository": "fabrikam web"}}'
ta() { t "$1"; : > "$AZ_LOG"; unset AZ_NO_LOGIN AZ_NO_REPO AZ_DENIED AZ_PIPELINE; rm -f "$WORK/az-repo.json"; }

ta "kind: github without a codeHost key"; repo_with '{"schemaVersion": 6}'; run kind; code 0; has "github"
repo_with "$ADO"
ta "kind: azure-devops"; run kind; has "azure-devops"
ta "ado repo name and full"; run repo name; has "fabrikam web"; run repo full; has "Fabrikam Web/fabrikam web"
ta "ado permalink"; run permalink abc "docs/ship/a b.md"; code 0
has "https://dev.azure.com/contoso/Fabrikam%20Web/_git/fabrikam%20web?path=/docs/ship/a%20b.md&version=GCabc"
ta "ado pr list: states, dates, branches, empty oid"; run pr list --head ship/123-pay/04-plan-intent --base ship/123-pay/issue --state all --limit 30; code 0
has $'MERGED\t5\t2026-11-02T10:00:00Z\tabc\tship/123-pay/04-plan-intent\tship/123-pay/issue\tdocs: intent for AB#123'
has $'OPEN\t6\t2026-11-03T10:00:00Z\t-\tship/123-pay/05-design-spec'
grep -q -- "--source-branch ship/123-pay/04-plan-intent --target-branch ship/123-pay/issue --top 30" "$AZ_LOG" || fail "flags not mapped: $(cat "$AZ_LOG")"
ta "ado pr list --state open"; run pr list --state open; grep -q -- "--status active" "$AZ_LOG" || fail "open not mapped"
ta "ado pr view"; run pr view 5; code 0; has $'CLOSED\tmain\tdef'
ta "ado pr body"; run pr body 5; has "<!-- cuevik-ship:ratified -->"
ta "ado pr create links the work item"; printf 'line 1\nline 2\n' > "$WORK/body.md"
run pr create --base main --head ship/123-pay/07-execute-plan --title "feat: pay (AB#123)" --body-file "$WORK/body.md" --draft --work-item AB#123; code 0
has "https://dev.azure.com/contoso/Fabrikam%20Web/_git/fabrikam%20web/pullrequest/77"
grep -q -- "--draft true --work-items 123" "$AZ_LOG" || fail "draft or work item not passed: $(cat "$AZ_LOG")"
ta "ado repo view: an empty repo"; run repo view; code 0; has '"exists":true,"empty":true,"defaultBranch":null'
ta "ado repo view: main is the default"; echo '{"id": "r-1", "size": 120, "defaultBranch": "refs/heads/main", "remoteUrl": "u"}' > "$WORK/az-repo.json"
run repo view; code 0; has '"exists":true,"empty":false,"defaultBranch":"main","url":"u"'
ta "ado repo view: missing is an answer"; AZ_NO_REPO=1 run repo view; code 0; has '"exists":false'
ta "ado repo view: other errors fail"; AZ_DENIED=1 run repo view; code 1; has "Access denied"
ta "ado repo create"; run repo create; code 0; has "_git/fabrikam%20web"; grep -q -- "repos create --name fabrikam web" "$AZ_LOG" || fail "create not called"
ta "ado repo default-branch"; run repo default-branch main; code 0; grep -q -- "repos update --repository fabrikam web --default-branch main" "$AZ_LOG" || fail "update not called"
ta "ado pr create: several work items, delete the branch"
run pr create --base main --head init/express --title t --body-file "$WORK/body.md" --work-item AB#1 --work-item 2 --delete-branch; code 0
grep -q -- "--work-items 1 2 --delete-source-branch true" "$AZ_LOG" || fail "work items or delete not passed: $(cat "$AZ_LOG")"
ta "ado branch-policy"; run branch-policy main; code 0
has '"source":"branch-policies"'; has '"requiredReviewers":2'; has '"requiredChecks":["ci"]'; has '"linearHistory":true'; has '"allowForcePush":null'
ta "ado pipeline create"; run pipeline create --name cuevik-init-order --yml-path .azure-pipelines/cuevik-init-order.yml --branch init/bootstrap; code 0; has "12"
grep -q -- "pipelines create --name cuevik-init-order --repository fabrikam web --repository-type tfsgit --branch init/bootstrap --yml-path .azure-pipelines/cuevik-init-order.yml --skip-first-run true" "$AZ_LOG" || fail "create not called: $(cat "$AZ_LOG")"
ta "ado pipeline create reuses one by name"; AZ_PIPELINE=1 run pipeline create --name n --yml-path p --branch b; code 0; has "9"
grep -q "pipelines create" "$AZ_LOG" && fail "created twice"
ta "ado policy add-build"; run policy add-build --name init-order --pipeline-id 12 --branch main; code 0; has "41"
grep -q -- "--build-definition-id 12 --display-name init-order --blocking true --enabled true --manual-queue-only false --queue-on-source-update-only true --valid-duration 0" "$AZ_LOG" || fail "policy not created: $(cat "$AZ_LOG")"
ta "ado policy add-build reuses one by name"; run policy add-build --name ci --pipeline-id 4 --branch main; code 0
grep -q "policy build create" "$AZ_LOG" && fail "created twice"
ta "ado policy remove-build"; run policy remove-build --name ci --branch main; code 0; has "1"
grep -q "repos policy delete" "$AZ_LOG" || fail "not deleted"
ta "ado pr checks"; run pr checks 77; code 0; has $'rejected\tinit-order'; has $'approved\tWork item linking'
ta "ado auth: signed out"; AZ_NO_LOGIN=1 run auth; code 1; has "az login"
ta "CUEVIK_CONFIG wins over main"; repo_with ""; printf '%s' "$ADO" > "$WORK/cfg.json"; CUEVIK_CONFIG="$WORK/cfg.json" run kind; has "azure-devops"
ta "CUEVIK_CONFIG unreadable"; CUEVIK_CONFIG="$WORK/none.json" run kind; code 1; has "could not be read"
ta "ado without repository"; repo_with '{"codeHost": {"kind": "azure-devops", "organization": "o", "project": "p"}}'; run repo name; code 1; has "codeHost.repository are required"
ta "github pr create drops --work-item"; repo_with ""; run pr create --base main --head h --title t --body-file f --work-item 5
grep -q "^pr create --base main --head h --title t --body-file f$" "$GH_LOG" || fail "unexpected gh call: $(cat "$GH_LOG")"
t "github pr create drops --delete-branch"; run pr create --base main --head h --title t --body-file f --delete-branch
grep -q "^pr create --base main --head h --title t --body-file f$" "$GH_LOG" || fail "unexpected gh call: $(cat "$GH_LOG")"
t "github repo view"; run repo view; code 0
t "github repo create is Azure only (exit 3)"; run repo create; code 3
t "github pipeline, policy and pr checks are Azure only (exit 3)"
run pipeline create --name n --yml-path p --branch b; code 3; run policy add-build --name n --pipeline-id 1 --branch main; code 3; run pr checks 1; code 3

t "kind: the config is read from the default branch, here develop"
repo_develop '{"codeHost": {"kind": "azure-devops", "organization": "https://dev.azure.com/contoso", "project": "Fabrikam", "repository": "fabrikam-web"}}'
run kind; code 0; has "azure-devops"
t "kind: default branch unknown stops, it never assumes main"
repo_with ""; git -C "$WORK/repo" symbolic-ref --delete refs/remotes/origin/HEAD 2>/dev/null
run kind; code 1; has "the default branch of origin was not found"
repo_with ""

if [ "$FAILED" -gt 0 ]; then echo "codehost tests: $FAILED expectations failed in $CASES cases"; exit 1; fi
echo "codehost tests passed ($CASES cases)"
