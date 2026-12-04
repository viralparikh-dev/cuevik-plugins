# Tracker core

The work-item operations the plugins run: reading, filing and linking the issues or stories that
the work is tracked in. A caller names an operation (`item.view`) and runs it through
`tracker.sh`, never a `gh issue` or `gh api …/issues` command of its own.

```sh
bash "${CLAUDE_PLUGIN_ROOT}/references/contracts/tracker/tracker.sh" <operation> [<args>]
```

Scripts beside the contract call it by path from their own folder
(`<plugin>/scripts/` → `../references/contracts/tracker/tracker.sh`).

## The tracker

`tracker.kind` in `.cuevik/config.json` on the default branch (config contract; `branching.md`) picks it:

| `tracker.kind` | Tracker | Needs |
| --- | --- | --- |
| absent, or `github` | GitHub Issues, in the repo of the current folder's `origin` | `gh` signed in |
| `azure-devops` | Azure Boards | `az` with the `azure-devops` extension, signed in (`az login`) or `AZURE_DEVOPS_EXT_PAT` set; `jq` |

A step that writes the config before it reaches the default branch (cuevik-start's bootstrap or adopt) sets
`CUEVIK_CONFIG=<path to the file>` for the call; the file is read as it is, and an unreadable one
is an error, never a fallback to the default branch.

`jq` is needed whenever the config has a `tracker` key, to read it; a repo without the key never
needs it.

### Azure Boards settings

All from `tracker` in the project's config, never from a plugin: `organization`
(`https://dev.azure.com/<org>`) and `project` are required. The rest default to the stock Agile
process and are overridden for an inherited one:

| Key | Default | Used for |
| --- | --- | --- |
| `workItemTypes` | `epic` Epic, `feature` Feature, `story` User Story, `bug` Bug | the role label `item.view` adds; `--type` / `--label` in `item.list` and `item.query` |
| `states.done` | Closed, Resolved | `state` `closed`, `stateReason` `COMPLETED` |
| `states.removed` | Removed | `state` `closed`, `stateReason` `NOT_PLANNED` |
| `fields.acceptanceCriteria` | `Microsoft.VSTS.Common.AcceptanceCriteria` | `acceptanceCriteria` |
| `fields.storyPoints` | `Microsoft.VSTS.Scheduling.StoryPoints` | `storyPoints` |

Any other state is `open`. On GitHub, `fields.acceptanceCriteria` is the body heading whose section
is the acceptance criteria (default `Acceptance criteria`); `storyPoints` is `null` (a board field:
read it with the board core).

## Results

| Exit | Meaning | Do |
| --- | --- | --- |
| 0 | done | use the output |
| 1 | the tracker refused or failed | stderr says why; the caller decides whether to stop |
| 2 | wrong usage | a bug in the caller |
| 3 | this tracker does not support the operation | skip it, report it where the caller says, and carry on |

## Operations

| Operation | `tracker.sh` | Output |
| --- | --- | --- |
| `item.view` | `view <id>` | JSON, the same keys on every tracker: `id`, `type`, `title`, `state` (`open`/`closed`), `stateReason`, `rawState` (the tracker's own state name), `url`, `labels[]`, `body`, `description`, `acceptanceCriteria`, `storyPoints`, `areaPath`, `iterationPath`, `parent` (`{id, type}` or `null`). On Azure Boards `labels` is the role of the item's type (`story`, `epic`, `feature`, `bug`) followed by its tags, and `body` / `description` / `acceptanceCriteria` are the stored text: Markdown when `tracker.sh` wrote it, HTML otherwise. On GitHub `type` is the first role label, and `areaPath`, `iterationPath` and `parent` are `null` (use `item.parent`) |
| `item.field` | `field <id> headline\|labels\|body` | plain text, for scripts: `headline` is id, title, state, stateReason (`-` when none) and url joined by `\037`; `labels` comma-separated; `body` as stored |
| `item.list` | `list --label <l> [--search <q>] [--state open\|closed\|all] [--limit <n>]` | JSON array: `id`, `title`, `state`, `url`, `body` |
| `item.create` | `create --title <t> --body-file <f> [--label <l>]… [--type <t>]` | the new item's URL; its id is the last segment |
| `item.edit` | `edit <id> [--title <t>] [--body-file <f>] [--add-label <l>]… [--remove-label <l>]… [--type <t>]` | — |
| `item.comment` | `comment <id> --body <text>` | — |
| `item.close` | `close <id> --reason "not planned"\|completed [--comment <text>]` | — |
| `item.parent` | `parent <id>` | the parent's id, or nothing |
| `item.link` | `link <id> --parent <p> [--replace]` · `link <id> --blocked-by <p>` | — |
| `item.query` | `query [--type <role or type name>] [--state open\|closed\|all\|<state name>] [--area <path>] [--iteration <path>] [--tag <tag>] [--limit <n>]` | JSON array of ids. Azure Boards only (WIQL; `--area` and `--iteration` match the path and everything under it, `--tag` the items carrying that tag); GitHub exits 3 |
| `tracker.kind` | `kind` | `github` or `azure-devops` |
| `tracker.auth` | `auth` | exit 0 when signed in; otherwise stderr says how to sign in |

### Writing to Azure Boards

The write operations take the same arguments on both trackers. On Azure Boards:

| Operation | What it does |
| --- | --- |
| `item.create` | The type is `--type` (a role, `story`, `epic`, `feature` or `bug`, mapped through `workItemTypes`, or any type name, e.g. `Task`); without it, the first label that is a role; neither, the story type (Azure Boards has no `idea` type, so an idea is a story tagged `idea`). Every other label becomes a tag |
| `item.create`, `item.edit` `--body-file` | Written as Markdown (`multilineFieldsFormat`). A body section headed `Acceptance criteria` (any heading level) goes to the acceptance criteria field (`fields.acceptanceCriteria`); the rest is the description |
| labels | Tags. `--add-label` / `--remove-label` change the item's tags. A `priority:must`, `priority:should` or `priority:could` label also sets *Priority* to 1, 2 or 3 |
| `item.edit --type` | Changes the work item type |
| `item.comment` | A discussion comment |
| `item.close` | `completed` sets the first `states.done` state, `"not planned"` the first `states.removed`; `--comment` adds a discussion comment |
| `item.link` | `--parent` adds the parent link (`--replace` removes the old one first); `--blocked-by <p>` makes `<p>` a predecessor |

`item.create` makes the item, then writes its fields in a second call. When that second call fails,
it says so with the item's URL: re-run the write with `item.edit` on that id. Items written before
this, or by a person, keep their HTML text: `view` returns them as stored.

`<id>` is `41`, `#41`, `AB#41` or the item's URL. On Azure Boards `item.list` takes `--label` as
a role (`story`) and ignores `--search` (GitHub search syntax). On GitHub `--label` may be left out when `--search` is given. `--replace` moves an item that already has a parent; use
it only on the operator's yes. Labels and issue types are created by the caller before first use
(`gh label create`, the caller's own rules); `tracker.sh` never creates them.
