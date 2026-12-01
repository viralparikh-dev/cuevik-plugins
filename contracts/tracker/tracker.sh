#!/usr/bin/env bash
# cuevik tracker core: the work-item operations the plugins run, behind one interface (tracker.md).
#
# Usage:  bash tracker.sh <operation> [<args>]
#   view <id>                                  the item as JSON: id, title, state (open|closed),
#                                              stateReason, url, labels[], body
#   field <id> headline|labels|body            one fact as plain text, for scripts:
#                                                headline  id, title, state, stateReason, url, joined by \037
#                                                labels    label names, comma-separated
#                                                body      the description, as stored
#   list --label <l> [--search <q>] [--state open|closed|all] [--limit <n>]
#                                              JSON array: id, title, state, url, body
#   create --title <t> --body-file <f> [--label <l>]... [--type <t>]
#                                              prints the new item's URL; its id is the last segment
#   edit <id> [--title <t>] [--body-file <f>] [--add-label <l>]... [--remove-label <l>]... [--type <t>]
#   comment <id> --body <text>
#   close <id> --reason "not planned"|completed [--comment <text>]
#   parent <id>                                the parent item's id, or nothing
#   link <id> --parent <p> [--replace]         file <id> under <p>
#   link <id> --blocked-by <p>                 <id> is blocked by <p>
#
# Tracker: GitHub Issues, through gh (signed in), in the repo of the current folder's origin.
#
# Exit: 0 done. 1 the call failed: stderr holds what the tracker said. 2 wrong usage.
#       3 this tracker does not support the operation (a read-only tracker): skip it and report.
# Bash 3.2 and Git Bash safe.

usage() { printf 'usage: tracker.sh view|field|list|create|edit|comment|close|parent|link ... (see tracker.md)\n' >&2; exit 2; }
[ "$#" -ge 1 ] || usage
OP="$1"; shift

id_arg() {  # the id from 41, #41 or a URL
  local id="${1##*/}"; id="${id#\#}"
  case "$id" in '' | *[!0-9]*) printf 'tracker.sh: not an item id: %s\n' "$1" >&2; exit 2 ;; esac
  printf '%s' "$id"
}
repo() { gh repo view --json nameWithOwner --jq .nameWithOwner | tr -d '\r'; }
rest_id() { gh api "repos/$(repo)/issues/$1" --jq .id | tr -d '\r'; }

# The id, for every operation that takes one first. Checked here, not inside $(...), where an exit
# would end only the subshell.
case "$OP" in
  view | field | edit | comment | close | parent | link) [ "$#" -ge 1 ] || usage; ID="$(id_arg "$1")" || exit 2 ;;
esac

case "$OP" in
  view)
    [ "$#" -eq 1 ] || usage
    exec gh issue view "$ID" --json number,title,state,stateReason,url,labels,body \
      --jq '{id: .number, title, state: (.state | ascii_downcase), stateReason, url, labels: [.labels[].name], body}' ;;
  field)
    [ "$#" -eq 2 ] || usage
    id="$ID"
    case "$2" in
      headline) exec gh issue view "$id" --json number,title,state,stateReason,url \
        --jq '[(.number | tostring), .title, .state, (.stateReason // "-"), .url] | join("\u001f")' ;;
      labels) exec gh issue view "$id" --json labels --jq '[.labels[].name] | join(",")' ;;
      body) exec gh issue view "$id" --json body --jq '.body' ;;
      *) usage ;;
    esac ;;
  list)
    exec gh issue list "$@" --json number,title,state,url,body \
      --jq '[.[] | {id: .number, title, state: (.state | ascii_downcase), url, body}]' ;;
  create) exec gh issue create "$@" ;;
  edit) [ "$#" -ge 2 ] || usage; shift; exec gh issue edit "$ID" "$@" ;;
  comment) [ "$#" -ge 2 ] || usage; shift; exec gh issue comment "$ID" "$@" ;;
  close) [ "$#" -ge 2 ] || usage; shift; exec gh issue close "$ID" "$@" ;;
  parent)
    [ "$#" -eq 1 ] || usage
    out="$(gh api "repos/$(repo)/issues/$ID/parent" --jq .number 2>/dev/null)" || exit 0  # 404: no parent
    printf '%s\n' "$out" | tr -d '\r' ;;
  link)
    [ "$#" -ge 3 ] || usage
    id="$ID"; other="$(id_arg "$3")" || exit 2
    case "$2" in
      --parent)
        p="$other"; sub="$(rest_id "$id")" || exit 1
        if [ "${4:-}" = "--replace" ]; then
          exec gh api -X POST "repos/$(repo)/issues/$p/sub_issues" -F sub_issue_id="$sub" -F replace_parent=true --silent
        fi
        exec gh api -X POST "repos/$(repo)/issues/$p/sub_issues" -F sub_issue_id="$sub" --silent ;;
      --blocked-by)
        pre="$(rest_id "$other")" || exit 1
        exec gh api -X POST "repos/$(repo)/issues/$id/dependencies/blocked_by" -F issue_id="$pre" --silent ;;
      *) usage ;;
    esac ;;
  *) usage ;;
esac
