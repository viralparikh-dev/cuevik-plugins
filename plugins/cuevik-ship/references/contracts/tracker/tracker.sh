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
#   query [--type <t>] [--state <s>] [--area <path>] [--iteration <path>] [--tag <t>]
#                                              JSON array of ids (Azure DevOps only)
#   kind                                       github or azure-devops
#   auth                                       exit 0 when signed in to the tracker
#
# Tracker: .cuevik/config.json on origin's default branch (or the file CUEVIK_CONFIG names), key tracker.kind. Absent: GitHub Issues, through gh
# (signed in), in the repo of the current folder's origin. azure-devops: Azure Boards, through az
# with the azure-devops extension (signed in, or AZURE_DEVOPS_EXT_PAT set); it needs jq.
# An id is 41, #41, AB#41 or the item's URL.
#
# Exit: 0 done. 1 the call failed: stderr holds what the tracker said. 2 wrong usage.
#       3 this tracker does not support the operation: skip it and report.
# Bash 3.2 and Git Bash safe.

usage() { printf 'usage: tracker.sh view|field|list|query|create|edit|comment|close|parent|link|kind|auth ... (see tracker.md)\n' >&2; exit 2; }
[ "$#" -ge 1 ] || usage
OP="$1"; shift

id_arg() {  # the id from 41, #41, AB#41 or a URL
  local id="${1##*/}"; id="${id#AB}"; id="${id#\#}"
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

# ---- which tracker -------------------------------------------------------------------------------
# Read from the default branch, as every cuevik step does. <commit>:<path>, never origin/<branch>:<path>:
# Git Bash on Windows rewrites the latter into a path list.
# CUEVIK_CONFIG=<file> reads that file instead: for a step that writes the config before it is there
# (cuevik-start's bootstrap or adopt). Unreadable: stop, never fall back.
CONFIG=""
if [ -n "${CUEVIK_CONFIG:-}" ]; then
  CONFIG="$(tr -d '\r' < "$CUEVIK_CONFIG" 2>/dev/null)" || { printf 'tracker.sh: CUEVIK_CONFIG %s could not be read.\n' "$CUEVIK_CONFIG" >&2; exit 1; }
else
  # Nothing fetched from origin yet: there is no config to read. Otherwise the default branch has to be
  # known (branching.md): a config is never read from an assumed main.
  if [ -n "$(git for-each-ref --count=1 refs/remotes/origin 2>/dev/null)" ]; then
    SELF="${BASH_SOURCE[0]//\\//}"
    case "$SELF" in */*) SELF_DIR="${SELF%/*}" ;; *) SELF_DIR="." ;; esac
    DEFAULT_BRANCH="$(bash "$SELF_DIR/../branching/branching.sh" default)" || exit 1
    base_sha="$(git rev-parse --verify -q "origin/$DEFAULT_BRANCH" 2>/dev/null)"
    [ -z "$base_sha" ] || CONFIG="$(git show "$base_sha:.cuevik/config.json" 2>/dev/null | tr -d '\r')"
  fi
fi
KIND="github"
if printf '%s' "$CONFIG" | grep -q '"tracker"'; then   # jq only when the key is there: GitHub-only repos never need it
  command -v jq >/dev/null 2>&1 || { printf 'tracker.sh: .cuevik/config.json has a tracker key; reading it needs jq. Install jq, then re-run.\n' >&2; exit 1; }
  KIND="$(printf '%s' "$CONFIG" | jq -r '.tracker.kind // "github"')"
fi
case "$KIND" in github | azure-devops) ;; *) printf 'tracker.sh: tracker.kind %s is not supported.\n' "$KIND" >&2; exit 1 ;; esac
[ "$OP" != "kind" ] || { printf '%s\n' "$KIND"; exit 0; }

# ---- Azure Boards -------------------------------------------------------------------------------
if [ "$KIND" = "azure-devops" ]; then
  # The settings, with the stock Agile names as defaults: an inherited process overrides any of them.
  S="$(printf '%s' "$CONFIG" | jq -c '.tracker | {
    org: (.organization // "" | sub("/+$"; "")), project: (.project // ""),
    types: ({epic: "Epic", feature: "Feature", story: "User Story", bug: "Bug"} + (.workItemTypes // {})),
    done: (.states.done // ["Closed", "Resolved"]), removed: (.states.removed // ["Removed"]),
    ac: (.fields.acceptanceCriteria // "Microsoft.VSTS.Common.AcceptanceCriteria"),
    points: (.fields.storyPoints // "Microsoft.VSTS.Scheduling.StoryPoints") }')"
  ORG="$(printf '%s' "$S" | jq -r .org)"; PROJECT="$(printf '%s' "$S" | jq -r .project)"
  { [ -n "$ORG" ] && [ -n "$PROJECT" ]; } || { printf 'tracker.sh: tracker.organization and tracker.project are required for azure-devops.\n' >&2; exit 1; }
  command -v az >/dev/null 2>&1 || { printf 'tracker.sh: the Azure CLI (az) is not installed. Install it, then: az extension add --name azure-devops\n' >&2; exit 1; }
  show() { az boards work-item show --id "$1" --org "$ORG" --output json; }
  # One item, normalised. Labels carry the cuevik role of its type (story, epic, feature, bug) and its
  # tags, so a caller's label checks work on either tracker.
  NORMALISE='(.fields // {}) as $f | ($f["System.State"] // "") as $st |
    ([$s.types | to_entries[] | select(.value == $f["System.WorkItemType"]) | .key]) as $roles |
    { id: .id, type: $f["System.WorkItemType"], title: $f["System.Title"],
      state: (if ($s.done + $s.removed | index($st)) then "closed" else "open" end),
      stateReason: (if ($s.removed | index($st)) then "NOT_PLANNED" elif ($s.done | index($st)) then "COMPLETED" else null end),
      rawState: $st,
      url: ($s.org + "/" + ($s.project | @uri) + "/_workitems/edit/" + (.id | tostring)),
      labels: ($roles + (($f["System.Tags"] // "") | split(";") | map(gsub("^ +| +$"; "")) | map(select(length > 0)))),
      body: ($f["System.Description"] // ""), description: ($f["System.Description"] // ""),
      acceptanceCriteria: ($f[$s.ac] // null), storyPoints: ($f[$s.points] // null),
      areaPath: $f["System.AreaPath"], iterationPath: $f["System.IterationPath"],
      parent: (if $f["System.Parent"] then {id: $f["System.Parent"], type: null} else null end) }'
  item() { local raw; raw="$(show "$1")" || return 1; printf '%s' "$raw" | jq -c --argjson s "$S" "$NORMALISE"; }
  case "$OP" in
    auth)
      az extension show --name azure-devops >/dev/null 2>&1 \
        || { printf 'tracker.sh: the azure-devops extension is missing: az extension add --name azure-devops\n' >&2; exit 1; }
      [ -n "${AZURE_DEVOPS_EXT_PAT:-}" ] || az account show >/dev/null 2>&1 \
        || { printf 'tracker.sh: az is not signed in. Run az login (or set AZURE_DEVOPS_EXT_PAT), then re-run.\n' >&2; exit 1; } ;;
    view)
      [ "$#" -eq 1 ] || usage
      it="$(item "$ID")" || exit 1
      p="$(printf '%s' "$it" | jq -r '.parent.id // empty')"
      if [ -n "$p" ]; then
        pt="$(show "$p" | jq -r '.fields["System.WorkItemType"] // empty')" || pt=""
        it="$(printf '%s' "$it" | jq -c --arg t "$pt" '.parent.type = (if $t == "" then null else $t end)')"
      fi
      printf '%s\n' "$it" ;;
    field)
      [ "$#" -eq 2 ] || usage
      it="$(item "$ID")" || exit 1
      case "$2" in
        headline) printf '%s' "$it" | jq -r '[(.id | tostring), .title, (.state | ascii_upcase), (.stateReason // "-"), .url] | join("\u001f")' ;;
        labels) printf '%s' "$it" | jq -r '.labels | join(",")' ;;
        body) printf '%s' "$it" | jq -r '.body' ;;
        *) usage ;;
      esac ;;
    parent) [ "$#" -eq 1 ] || usage; it="$(item "$ID")" || exit 1; printf '%s' "$it" | jq -r '.parent.id // empty' ;;
    query | list)
      TYPE=""; STATE=""; AREA=""; ITER=""; LIMIT=""; TAG=""
      while [ "$#" -gt 0 ]; do
        [ "$#" -ge 2 ] || usage
        case "$1" in
          --type | --label) TYPE="$(printf '%s' "$S" | jq -r --arg k "$2" '.types[$k] // $k')" ;;
          --state) [ "$2" = "all" ] || STATE="$2" ;;   # open, closed, all, or a state name
          --area) AREA="$2" ;; --iteration) ITER="$2" ;; --tag) TAG="$2" ;;
          --limit) case "$2" in '' | *[!0-9]*) usage ;; esac; LIMIT="$2" ;;
          --search) ;;   # GitHub search syntax: not translated
          *) usage ;;
        esac
        shift 2
      done
      q() { printf '%s' "$1" | sed "s/'/''/g"; }
      W="[System.TeamProject] = '$(q "$PROJECT")'"
      [ -z "$TYPE" ] || W="$W AND [System.WorkItemType] = '$(q "$TYPE")'"
      [ -z "$AREA" ] || W="$W AND [System.AreaPath] UNDER '$(q "$AREA")'"
      [ -z "$ITER" ] || W="$W AND [System.IterationPath] UNDER '$(q "$ITER")'"
      [ -z "$TAG" ] || W="$W AND [System.Tags] CONTAINS '$(q "$TAG")'"
      closed_states() { printf '%s' "$S" | jq -r --arg q "'" '[.done[], .removed[]] | map($q + gsub($q; $q + $q) + $q) | join(", ")'; }
      case "$STATE" in
        "") ;;
        open) W="$W AND [System.State] NOT IN ($(closed_states))" ;;
        closed) W="$W AND [System.State] IN ($(closed_states))" ;;
        *) W="$W AND [System.State] = '$(q "$STATE")'" ;;
      esac
      out="$(az boards query --org "$ORG" --project "$PROJECT" --output json \
        --wiql "SELECT [System.Id], [System.Title], [System.State], [System.WorkItemType], [System.Description] FROM workitems WHERE $W ORDER BY [System.Id]")" || exit 1
      if [ "$OP" = "query" ]; then
        printf '%s' "$out" | jq -c --argjson n "${LIMIT:-0}" '[.[].id] | if $n > 0 then .[:$n] else . end'
      else
        printf '%s' "$out" | jq -c --argjson s "$S" --argjson n "${LIMIT:-0}" "[.[] | $NORMALISE | {id, title, state, url, body}] | if \$n > 0 then .[:\$n] else . end"
      fi ;;
    create | edit)
      # Writes. Text goes in as Markdown (multilineFieldsFormat), which az boards cannot set, so the
      # fields are written with one JSON Patch through az devops invoke. A body section headed
      # "Acceptance criteria" goes to the acceptance criteria field; the rest is the description.
      TITLE=""; BODYF=""; TYPE=""; ADD=""; DEL=""; HAS_BODY=""
      [ "$OP" = "create" ] || shift
      while [ "$#" -gt 0 ]; do
        [ "$#" -ge 2 ] || usage
        case "$1" in
          --title) TITLE="$2" ;;
          --body-file) BODYF="$2"; HAS_BODY=1 ;;
          --type) TYPE="$2" ;;
          --label | --add-label) ADD="$ADD$2"$'\n' ;;
          --remove-label) [ "$OP" = "edit" ] || usage; DEL="$DEL$2"$'\n' ;;
          *) usage ;;
        esac
        shift 2
      done
      if [ -n "$HAS_BODY" ]; then
        [ -r "$BODYF" ] || { printf 'tracker.sh: body file %s could not be read.\n' "$BODYF" >&2; exit 1; }
      fi
      # A role (story, epic, feature, bug) maps through workItemTypes; any other value is a type name.
      role_type() { printf '%s' "$S" | jq -r --arg k "$1" '.types[$k] // $k'; }
      if [ -n "$TYPE" ]; then TYPE="$(role_type "$TYPE")"; fi
      CUR_TAGS=""
      if [ "$OP" = "create" ]; then
        [ -n "$TITLE" ] || usage
        if [ -z "$TYPE" ]; then   # no --type: the first label that is a role, else the story type
          TYPE="$(printf '%s' "$ADD" | jq -nRr --argjson s "$S" '[inputs] as $l | [$l[] | select($s.types[.])] | first // "story" | $s.types[.]')" || exit 1
        fi
      else
        raw="$(show "$ID")" || exit 1
        CUR_TAGS="$(printf '%s' "$raw" | jq -r '.fields["System.Tags"] // ""')"
      fi
      # Tags: the labels that are not a role, plus the current ones on edit, minus the removed ones.
      TAGS="$(jq -nr --argjson s "$S" --arg cur "$CUR_TAGS" --arg add "$ADD" --arg del "$DEL" '
        def lines: split("\n") | map(gsub("^ +| +$"; "")) | map(select(length > 0));
        ($cur | split(";") | map(gsub("^ +| +$"; "")) | map(select(length > 0))) as $c
        | ($add | lines | map(select($s.types[.] | not))) as $a | ($del | lines) as $d
        | ($c + ($a - $c | unique)) - $d | join("; ")')"
      PRIO=""   # priority:must|should|could also sets the Priority field (1, 2, 3)
      while IFS= read -r l; do
        case "$l" in priority:must | priority:should | priority:could) [ -n "$PRIO" ] || PRIO="${l#priority:}" ;; esac
      done <<EOF
$ADD
EOF
      PATCH="$(mktemp 2>/dev/null || mktemp -t cuevik)" || exit 1
      trap 'rm -f "$PATCH"' EXIT
      { if [ -n "$HAS_BODY" ]; then tr -d '\r' < "$BODYF"; fi; } | jq -Rs \
        --argjson s "$S" --arg op "$OP" --arg title "$TITLE" --arg type "$TYPE" --arg tags "$TAGS" \
        --arg cur "$CUR_TAGS" --arg prio "$PRIO" --arg body "$HAS_BODY" '
        def section($h): split("\n") as $l
          | ([range(0; $l | length) | select($l[.] | ascii_downcase | test("^#+\\s*" + $h + "\\s*$"))] | first) as $i
          | if $i == null then {ac: null, rest: ($l | join("\n"))} else $l[$i + 1:] as $r
              | ([range(0; $r | length) | select($r[.] | test("^#+\\s"))] | first) as $e
              | {ac: ($r[:($e // ($r | length))] | join("\n") | gsub("^\\s+|\\s+$"; "")),
                 rest: ($l[:$i] + $r[($e // ($r | length)):] | join("\n") | gsub("^\\s+|\\s+$"; ""))} end;
        def set($f; $v): {op: "add", path: ("/fields/" + $f), value: $v};
        def md($f): {op: "add", path: ("/multilineFieldsFormat/" + $f), value: "Markdown"};
        (if $body == "" then null else section("acceptance criteria") end) as $b
        | [ (if $title != "" then set("System.Title"; $title) else empty end),
            (if $op == "edit" and $type != "" then set("System.WorkItemType"; $type) else empty end),
            (if $tags != $cur then set("System.Tags"; $tags) else empty end),
            (if $prio != "" then set("Microsoft.VSTS.Common.Priority"; {must: 1, should: 2, could: 3}[$prio]) else empty end),
            (if $b then (set("System.Description"; $b.rest), md("System.Description")) else empty end),
            (if $b and $b.ac then (set($s.ac; $b.ac), md($s.ac)) else empty end) ]' > "$PATCH" || exit 1
      if [ "$OP" = "create" ]; then
        # The item is made first with its type and title; the patch then writes the rest. A failed
        # patch leaves the item without its text: its URL is printed so a re-run edits it.
        new="$(az boards work-item create --org "$ORG" --project "$PROJECT" --type "$TYPE" --title "$TITLE" --output json)" || exit 1
        ID="$(printf '%s' "$new" | jq -r .id)"
        URL="$ORG/$(jq -rn --arg v "$PROJECT" '$v | @uri')/_workitems/edit/$ID"
        jq -c '[.[] | select(.path != "/fields/System.Title")]' "$PATCH" > "$PATCH.2" && mv "$PATCH.2" "$PATCH"
      fi
      if [ "$(jq length "$PATCH")" -gt 0 ]; then
        az devops invoke --org "$ORG" --area wit --resource workitems --route-parameters id="$ID" \
          --http-method PATCH --media-type application/json-patch+json --api-version 7.1 \
          --in-file "$PATCH" --output json >/dev/null \
          || { [ "$OP" != "create" ] || printf 'tracker.sh: created %s, but its fields could not be written; re-run with edit %s.\n' "$URL" "$ID" >&2; exit 1; }
      fi
      [ "$OP" != "create" ] || printf '%s\n' "$URL" ;;
    comment)
      [ "$#" -eq 3 ] && [ "$2" = "--body" ] || usage
      az boards work-item update --org "$ORG" --id "$ID" --discussion "$3" --output none ;;
    close)
      shift; REASON=""; NOTE=""
      while [ "$#" -gt 0 ]; do
        [ "$#" -ge 2 ] || usage
        case "$1" in --reason) REASON="$2" ;; --comment) NOTE="$2" ;; *) usage ;; esac
        shift 2
      done
      case "$REASON" in
        completed) ST="$(printf '%s' "$S" | jq -r '.done[0]')" ;;
        "not planned") ST="$(printf '%s' "$S" | jq -r '.removed[0]')" ;;
        *) usage ;;
      esac
      A=(--org "$ORG" --id "$ID" --state "$ST" --output none)
      [ -z "$NOTE" ] || A+=(--discussion "$NOTE")
      az boards work-item update "${A[@]}" ;;
    link)
      [ "$#" -ge 3 ] || usage
      other="$(id_arg "$3")" || exit 2
      rel() { az boards work-item relation "$1" --org "$ORG" --id "$ID" --relation-type "$2" --target-id "$3" --output none "${@:4}"; }
      case "$2" in
        --parent)
          if [ "${4:-}" = "--replace" ]; then
            old="$(item "$ID" | jq -r '.parent.id // empty')" || exit 1
            if [ -n "$old" ] && [ "$old" != "$other" ]; then rel remove parent "$old" --yes || exit 1; fi
            [ "$old" != "$other" ] || exit 0
          fi
          rel add parent "$other" ;;
        --blocked-by) rel add predecessor "$other" ;;
        *) usage ;;
      esac ;;
    *) usage ;;
  esac
  exit $?
fi

# ---- GitHub Issues ---------------------------------------------------------------------------------
case "$OP" in
  auth) [ "$#" -eq 0 ] || usage; exec gh auth status ;;
  query) printf 'tracker.sh: query skipped: GitHub Issues has no work-item query; use list.\n' >&2; exit 3 ;;
  view)
    [ "$#" -eq 1 ] || usage
    # Acceptance criteria: the body section under this heading (tracker.fields.acceptanceCriteria).
    # Quotes and backslashes are dropped: the heading goes into the jq program as a literal.
    H="Acceptance criteria"
    [ -z "$CONFIG" ] || ! printf '%s' "$CONFIG" | grep -q '"tracker"' \
      || H="$(printf '%s' "$CONFIG" | jq -r '.tracker.fields.acceptanceCriteria // "Acceptance criteria"')"
    H="$(printf '%s' "$H" | tr -d '"\\')"
    exec gh issue view "$ID" --json number,title,state,stateReason,url,labels,body --jq '
      def section($h): split("\n") as $l
        | ([range(0; $l | length) | select($l[.] | ascii_downcase | test("^#+\\s*" + ($h | ascii_downcase) + "\\s*$"))] | first) as $i
        | if $i == null then null else $l[$i + 1:] as $r
            | ([range(0; $r | length) | select($r[.] | test("^#+\\s"))] | first) as $e
            | $r[:($e // ($r | length))] | join("\n") | gsub("^\\s+|\\s+$"; "") end;
      [.labels[].name] as $names
      | {id: .number, type: ([$names[] | select(. == "story" or . == "epic" or . == "bug" or . == "feature")] | first),
         title, state: (.state | ascii_downcase), stateReason, rawState: .state, url, labels: $names,
         body, description: .body, acceptanceCriteria: ((.body // "") | section("'"$H"'")),
         storyPoints: null, areaPath: null, iterationPath: null, parent: null}' ;;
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
