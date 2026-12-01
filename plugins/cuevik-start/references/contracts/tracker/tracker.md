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

GitHub Issues, in the repo of the current folder's `origin`, through `gh` (signed in).

## Results

| Exit | Meaning | Do |
| --- | --- | --- |
| 0 | done | use the output |
| 1 | the tracker refused or failed | stderr says why; the caller decides whether to stop |
| 2 | wrong usage | a bug in the caller |
| 3 | this tracker does not support the operation (a read-only tracker) | skip it, report it where the caller says, and carry on |

## Operations

| Operation | `tracker.sh` | Output |
| --- | --- | --- |
| `item.view` | `view <id>` | JSON: `id`, `title`, `state` (`open`/`closed`), `stateReason`, `url`, `labels[]`, `body` |
| `item.field` | `field <id> headline\|labels\|body` | plain text, for scripts: `headline` is id, title, state, stateReason (`-` when none) and url joined by `\037`; `labels` comma-separated; `body` as stored |
| `item.list` | `list --label <l> [--search <q>] [--state open\|closed\|all] [--limit <n>]` | JSON array: `id`, `title`, `state`, `url`, `body` |
| `item.create` | `create --title <t> --body-file <f> [--label <l>]… [--type <t>]` | the new item's URL; its id is the last segment |
| `item.edit` | `edit <id> [--title <t>] [--body-file <f>] [--add-label <l>]… [--remove-label <l>]… [--type <t>]` | — |
| `item.comment` | `comment <id> --body <text>` | — |
| `item.close` | `close <id> --reason "not planned"\|completed [--comment <text>]` | — |
| `item.parent` | `parent <id>` | the parent's id, or nothing |
| `item.link` | `link <id> --parent <p> [--replace]` · `link <id> --blocked-by <p>` | — |

`<id>` is `41`, `#41` or the item's URL. `--replace` moves an item that already has a parent; use
it only on the operator's yes. Labels and issue types are created by the caller before first use
(`gh label create`, the caller's own rules); `tracker.sh` never creates them.
