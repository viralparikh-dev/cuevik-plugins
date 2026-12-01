# Contract: the tracker core

The work-item operations more than one plugin runs, written once so the plugins cannot drift
apart on a command, and so a second tracker can be added behind the same names.

| File | What it is |
|---|---|
| `tracker.md` | The operations (`item.view`, `item.field`, `item.list`, `item.create`, `item.edit`, `item.comment`, `item.close`, `item.parent`, `item.link`, `item.query`, `tracker.kind`, `tracker.auth`), the trackers (GitHub Issues; Azure Boards, read-only) and their settings. Skills load this file. |
| `tracker.sh` | The operations as one script. Skills and plugin scripts run it; nothing else calls `gh issue`. |

Like the board core it has no schema: it describes calls, not a file in the project repo.

## Consumers

| Plugin | Uses it to |
|---|---|
| `cuevik-start` | `adopt`: read a sample story and the open epics, to check the settings and draft `PRODUCT.md` |
| `cuevik-ship` | read the issue a step works on, file ideas and stories, link them, and write the References block |

Each consumer keeps a copy of this folder at `plugins/<plugin>/references/contracts/tracker/`,
declared in [`../consumers.json`](../consumers.json).

## Changing it

1. Edit `tracker.md` and `tracker.sh`.
2. `python scripts/check-contracts.py --sync` copies the folder over every consumer's copy, then
   runs the checks.
