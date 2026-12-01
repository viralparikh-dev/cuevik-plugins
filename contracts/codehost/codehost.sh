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
#   pr create --base <b> --head <b> --title <t> --body-file <f> [--draft]
#                                            prints the new PR's URL
#   branch-policy <branch>                   what protects <branch>, as JSON (report only):
#                                            source, requiredReviewers, requiredChecks[],
#                                            linearHistory, allowForcePush
#
# Code host: GitHub, through gh (signed in), for the repo of the current folder's origin.
#
# Exit: 0 done. 1 the call failed: stderr holds what the host said. 2 wrong usage.
#       3 this code host does not support the operation: skip it and report.
# Bash 3.2 and Git Bash safe.

usage() { printf 'usage: codehost.sh auth|repo|permalink|pr|branch-policy ... (see codehost.md)\n' >&2; exit 2; }
[ "$#" -ge 1 ] || usage
OP="$1"; shift
number() { case "$1" in '' | *[!0-9]*) printf 'codehost.sh: not a PR number: %s\n' "$1" >&2; exit 2 ;; esac; }
full() { gh repo view --json nameWithOwner --jq .nameWithOwner | tr -d '\r'; }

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
      create) exec gh pr create "$@" ;;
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
