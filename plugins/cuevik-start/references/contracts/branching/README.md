# Contract: the branching core

Which branch the plugins build on, written once so they cannot drift apart on it.

| File | What it is |
|---|---|
| `branching.md` | The operation (`branch.default`), the lookup order and what a skill does when nothing is found. Skills load this file. |
| `branching.sh` | The lookup as a script. Skills and plugin scripts run it. |

Like the board, tracker and code host cores it has no schema: it describes calls, not a file in the
project repo.

## Consumers

| Plugin | Uses it to |
|---|---|
| `cuevik-start` | cut `init/` branches from the default branch, target PRs at it and read `.cuevik/` from it |
| `cuevik-docs` | audit and update documents against the default branch |
| `cuevik-ship` | cut work branches from the default branch, run the gates against it and open code PRs into it |

Each consumer keeps a copy of this folder at `plugins/<plugin>/references/contracts/branching/`,
declared in [`../consumers.json`](../consumers.json).

## Changing it

1. Edit `branching.md` and `branching.sh`.
2. `python scripts/check-contracts.py --sync` copies the folder over every consumer's copy, then
   runs the checks.
3. `bash scripts/test-branching.sh`.
