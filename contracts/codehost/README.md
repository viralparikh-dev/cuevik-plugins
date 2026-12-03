# Contract: the code host core

The repository and pull-request operations more than one plugin runs, written once so the plugins
cannot drift apart on a command, and so a second code host can be added behind the same names.

| File | What it is |
|---|---|
| `codehost.md` | The operations (`auth.check`, `repo.name`, `repo.view`, `repo.create`, `repo.defaultBranch`, `file.permalink`, `pr.list`, `pr.view`, `pr.body`, `pr.create`, `branch.policy`, `codehost.kind`), the code hosts (GitHub; Azure Repos) and their results. Skills load this file. |
| `codehost.sh` | The operations as one script. Skills and plugin scripts run it; nothing else calls `gh pr` or `gh repo`. |

Like the board and tracker cores it has no schema: it describes calls, not a file in the project
repo.

## Consumers

| Plugin | Uses it to |
|---|---|
| `cuevik-start` | `adopt`: check sign-in, report the branch policy and open the adopt PR, on GitHub or Azure Repos |
| `cuevik-ship` | read the state of each step's PR for the gates and cleanup, write permalinks, and open PRs |

Each consumer keeps a copy of this folder at `plugins/<plugin>/references/contracts/codehost/`,
declared in [`../consumers.json`](../consumers.json).

## Changing it

1. Edit `codehost.md` and `codehost.sh`.
2. `python scripts/check-contracts.py --sync` copies the folder over every consumer's copy, then
   runs the checks.
