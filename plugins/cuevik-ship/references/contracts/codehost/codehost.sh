#!/usr/bin/env bash
# cuevik code host core: the repository and pull-request operations the plugins run (codehost.md).
#
# Usage:  bash codehost.sh <operation> [<args>]
#   auth                                     exit 0 when signed in to the code host
#   repo name|full                           the repo's name, or owner/name
#   permalink <sha> <path>                   a browser link to <path> at commit <sha>
#   pr list [--head <b>] [--base <b>] [--state open|closed|merged|all] [--limit <n>]
#                                            one line per PR, tab-separated, title last:
#                                            state number date head_oid head base title
#                                              state  MERGED, OPEN or CLOSED
#                                              date   merged date when merged, else created date
#                                            An empty field is written "-": tab is whitespace to read's
#                                            IFS, so an empty field would shift the ones after it.
#   pr view <n>                              state, base and head_oid, tab-separated
#   pr body <n>                              the PR's description
#   pr create --base <b> --head <b> --title <t> --body-file <f> [--draft] [--work-item <id>]
#                                            prints the new PR's URL; --work-item links an Azure
#                                            Boards item (Azure Repos only; ignored on GitHub)
#   branch-policy <branch>                   what protects <branch>, as JSON (report only):
#                                            source, requiredReviewers, requiredChecks[],
#                                            linearHistory, allowForcePush
#   kind                                     github or azure-devops
#
# Code host: .cuevik/config.json on origin/main (or the file CUEVIK_CONFIG names), key codeHost.kind. Absent: GitHub, through gh
# (signed in), for the repo of the current folder's origin. azure-devops: Azure Repos, through az
# with the azure-devops extension (signed in, or AZURE_DEVOPS_EXT_PAT set), for codeHost.repository
# in codeHost.organization / codeHost.project; it needs jq.
#
# Exit: 0 done. 1 the call failed: stderr holds what the host said. 2 wrong usage.
#       3 this code host does not support the operation: skip it and report.
# Bash 3.2 and Git Bash safe.

usage() { printf 'usage: codehost.sh auth|repo|permalink|pr|branch-policy|kind ... (see codehost.md)\n' >&2; exit 2; }
[ "$#" -ge 1 ] || usage
OP="$1"; shift
number() { case "$1" in '' | *[!0-9]*) printf 'codehost.sh: not a PR number: %s\n' "$1" >&2; exit 2 ;; esac; }
full() { gh repo view --json nameWithOwner --jq .nameWithOwner | tr -d '\r'; }

# ---- which code host ------------------------------------------------------------------------------
# Read from origin/main, as every cuevik step does (<commit>:<path>: Git Bash rewrites origin/main:<path>).
# CUEVIK_CONFIG=<file> reads that file instead: for a step that writes the config before it is on
# main (cuevik-start's bootstrap or adopt). Unreadable: stop, never fall back.
CONFIG=""
if [ -n "${CUEVIK_CONFIG:-}" ]; then
  CONFIG="$(tr -d '\r' < "$CUEVIK_CONFIG" 2>/dev/null)" || { printf 'codehost.sh: CUEVIK_CONFIG %s could not be read.\n' "$CUEVIK_CONFIG" >&2; exit 1; }
else
  main_sha="$(git rev-parse --verify -q origin/main 2>/dev/null)"
  [ -z "$main_sha" ] || CONFIG="$(git show "$main_sha:.cuevik/config.json" 2>/dev/null | tr -d '\r')"
fi
KIND="github"
if printf '%s' "$CONFIG" | grep -q '"codeHost"'; then   # jq only when the key is there
  command -v jq >/dev/null 2>&1 || { printf 'codehost.sh: .cuevik/config.json has a codeHost key; reading it needs jq. Install jq, then re-run.\n' >&2; exit 1; }
  KIND="$(printf '%s' "$CONFIG" | jq -r '.codeHost.kind // "github"')"
fi
case "$KIND" in github | azure-devops) ;; *) printf 'codehost.sh: codeHost.kind %s is not supported.\n' "$KIND" >&2; exit 1 ;; esac
[ "$OP" != "kind" ] || { printf '%s\n' "$KIND"; exit 0; }

# ---- Azure Repos ------------------------------------------------------------------------------------
if [ "$KIND" = "azure-devops" ]; then
  ORG="$(printf '%s' "$CONFIG" | jq -r '.codeHost.organization // "" | sub("/+$"; "")')"
  PROJECT="$(printf '%s' "$CONFIG" | jq -r '.codeHost.project // ""')"
  REPO="$(printf '%s' "$CONFIG" | jq -r '.codeHost.repository // ""')"
  { [ -n "$ORG" ] && [ -n "$PROJECT" ] && [ -n "$REPO" ]; } \
    || { printf 'codehost.sh: codeHost.organization, codeHost.project and codeHost.repository are required for azure-devops.\n' >&2; exit 1; }
  command -v az >/dev/null 2>&1 || { printf 'codehost.sh: the Azure CLI (az) is not installed. Install it, then: az extension add --name azure-devops\n' >&2; exit 1; }
  AT=(--org "$ORG" --project "$PROJECT" --output json)
  enc() { jq -rn --arg v "$1" '$v | @uri'; }
  BASE_URL="$ORG/$(enc "$PROJECT")/_git/$(enc "$REPO")"
  # One PR, as pr list prints it. Azure Repos states: active, completed (merged), abandoned.
  ROW='[(if .status == "completed" then "MERGED" elif .status == "abandoned" then "CLOSED" else "OPEN" end),
        (.pullRequestId | tostring), (if .status == "completed" then .closedDate else .creationDate end),
        (.lastMergeSourceCommit.commitId // ""), (.sourceRefName | sub("^refs/heads/"; "")),
        (.targetRefName | sub("^refs/heads/"; "")), .title] | map(if . == null or . == "" then "-" else . end)'
  case "$OP" in
    auth)
      az extension show --name azure-devops >/dev/null 2>&1 \
        || { printf 'codehost.sh: the azure-devops extension is missing: az extension add --name azure-devops\n' >&2; exit 1; }
      [ -n "${AZURE_DEVOPS_EXT_PAT:-}" ] || az account show >/dev/null 2>&1 \
        || { printf 'codehost.sh: az is not signed in. Run az login (or set AZURE_DEVOPS_EXT_PAT), then re-run.\n' >&2; exit 1; } ;;
    repo)
      [ "$#" -eq 1 ] || usage
      case "$1" in name) printf '%s\n' "$REPO" ;; full) printf '%s/%s\n' "$PROJECT" "$REPO" ;; *) usage ;; esac ;;
    permalink)
      [ "$#" -eq 2 ] || usage
      printf '%s?path=/%s&version=GC%s\n' "$BASE_URL" "$(enc "$2" | sed 's/%2F/\//g')" "$1" ;;
    pr)
      [ "$#" -ge 1 ] || usage
      sub="$1"; shift
      case "$sub" in
        list)
          A=(--repository "$REPO" --status all --top 100)
          while [ "$#" -gt 0 ]; do
            [ "$#" -ge 2 ] || usage
            case "$1" in
              --head) A+=(--source-branch "$2") ;;
              --base) A+=(--target-branch "$2") ;;
              --state) case "$2" in open) A+=(--status active) ;; merged) A+=(--status completed) ;; closed) A+=(--status abandoned) ;; all) ;; *) usage ;; esac ;;
              --limit) case "$2" in '' | *[!0-9]*) usage ;; esac; A+=(--top "$2") ;;
              *) usage ;;
            esac
            shift 2
          done
          out="$(az repos pr list "${A[@]}" "${AT[@]}")" || exit 1   # a later --status or --top wins
          printf '%s' "$out" | jq -r ".[] | $ROW | @tsv" ;;
        view)
          [ "$#" -eq 1 ] || usage; number "$1"
          out="$(az repos pr show --id "$1" --org "$ORG" --output json)" || exit 1
          printf '%s' "$out" | jq -r "$ROW | [.[0], .[5], .[3]] | @tsv" ;;
        body)
          [ "$#" -eq 1 ] || usage; number "$1"
          out="$(az repos pr show --id "$1" --org "$ORG" --output json)" || exit 1
          printf '%s' "$out" | jq -r '.description // ""' ;;
        create)
          BASE=""; HEAD=""; TITLE=""; BODY=""; DRAFT="false"; WI=""
          while [ "$#" -gt 0 ]; do
            case "$1" in
              --draft) DRAFT="true"; shift; continue ;;
              --base | --head | --title | --body-file | --work-item) [ "$#" -ge 2 ] || usage ;;
              *) usage ;;
            esac
            case "$1" in --base) BASE="$2" ;; --head) HEAD="$2" ;; --title) TITLE="$2" ;; --body-file) BODY="$2" ;; --work-item) WI="${2##*#}" ;; esac
            shift 2
          done
          { [ -n "$BASE" ] && [ -n "$HEAD" ] && [ -n "$TITLE" ] && [ -r "$BODY" ]; } || usage
          A=(--repository "$REPO" --source-branch "$HEAD" --target-branch "$BASE" --title "$TITLE"
             --description "$(cat "$BODY")" --draft "$DRAFT")
          [ -z "$WI" ] || A+=(--work-items "$WI")
          out="$(az repos pr create "${A[@]}" "${AT[@]}")" || exit 1
          printf '%s/pullrequest/%s\n' "$BASE_URL" "$(printf '%s' "$out" | jq -r .pullRequestId)" ;;
        *) usage ;;
      esac ;;
    branch-policy)
      [ "$#" -eq 1 ] || usage
      rid="$(az repos show --repository "$REPO" "${AT[@]}" | jq -r .id)" || exit 1
      out="$(az repos policy list --repository-id "$rid" --branch "$1" "${AT[@]}")" || exit 1
      # Force push is a permission in Azure Repos, not a policy: allowForcePush is null (not known here).
      printf '%s' "$out" | jq -c '[.[] | select(.isEnabled and .isBlocking)] | {
        source: "branch-policies",
        requiredReviewers: ([.[] | select(.type.displayName == "Minimum number of reviewers") | .settings.minimumApproverCount] | max // 0),
        requiredChecks: [.[] | select(.type.displayName == "Build") | (.settings.displayName // ("build " + (.settings.buildDefinitionId | tostring)))] | unique,
        linearHistory: any(.[]; .type.displayName == "Require a merge strategy" and (.settings.allowNoFastForward | not) and (.settings.allowRebaseMerge | not)),
        allowForcePush: null }' ;;
    *) usage ;;
  esac
  exit $?
fi

# ---- GitHub -----------------------------------------------------------------------------------------
case "$OP" in
  auth) [ "$#" -eq 0 ] || usage; exec gh auth status ;;
  repo)
    [ "$#" -eq 1 ] || usage
    case "$1" in
      name) exec gh repo view --json name --jq .name ;;
      full) exec gh repo view --json nameWithOwner --jq .nameWithOwner ;;
      *) usage ;;
    esac ;;
  permalink)
    [ "$#" -eq 2 ] || usage
    r="$(full)"; [ -n "$r" ] || exit 1
    printf 'https://github.com/%s/blob/%s/%s\n' "$r" "$1" "$2" ;;
  pr)
    [ "$#" -ge 1 ] || usage
    sub="$1"; shift
    case "$sub" in
      list)
        exec gh pr list "$@" --json number,state,title,mergedAt,createdAt,headRefOid,headRefName,baseRefName \
          --jq '.[] | [.state, (.number | tostring), (.mergedAt // .createdAt), .headRefOid, .headRefName, .baseRefName, .title] | map(if . == null or . == "" then "-" else . end) | @tsv' ;;
      view) [ "$#" -eq 1 ] || usage; number "$1"; exec gh pr view "$1" --json state,baseRefName,headRefOid --jq '[.state, .baseRefName, .headRefOid] | map(if . == null or . == "" then "-" else . end) | @tsv' ;;
      body) [ "$#" -eq 1 ] || usage; number "$1"; exec gh pr view "$1" --json body --jq '.body' ;;
      create)
        # --work-item is for Azure Repos: on GitHub the PR body's Closes / Fixes line links the item.
        A=(); while [ "$#" -gt 0 ]; do
          case "$1" in --work-item) [ "$#" -ge 2 ] || usage; shift 2 ;; *) A+=("$1"); shift ;; esac
        done
        exec gh pr create "${A[@]}" ;;
      *) usage ;;
    esac ;;
  branch-policy)
    [ "$#" -eq 1 ] || usage
    r="$(full)"; [ -n "$r" ] || exit 1
    # The rules in force on the branch, from every active ruleset (rulesets are what cuevik-start sets).
    exec gh api "repos/$r/rules/branches/$1" --jq '{
      source: "rulesets",
      requiredReviewers: ([.[] | select(.type == "pull_request") | .parameters.required_approving_review_count] | max // 0),
      requiredChecks: [.[] | select(.type == "required_status_checks") | .parameters.required_status_checks[].context] | unique,
      linearHistory: any(.[]; .type == "required_linear_history"),
      allowForcePush: (any(.[]; .type == "non_fast_forward") | not)
    }' ;;
  *) usage ;;
esac
