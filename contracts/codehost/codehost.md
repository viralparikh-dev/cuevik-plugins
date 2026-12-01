# Code host core

The repository and pull-request operations the plugins run. A caller names an operation
(`pr.list`) and runs it through `codehost.sh`, never a `gh pr` or `gh repo` command of its own.
Plain `git` (fetch, push, branches, worktrees, `ls-remote`) is not here: it works the same on every
host.

```sh
bash "${CLAUDE_PLUGIN_ROOT}/references/contracts/codehost/codehost.sh" <operation> [<args>]
```

Scripts beside the contract call it by path from their own folder
(`<plugin>/scripts/` → `../references/contracts/codehost/codehost.sh`).

## The code host

GitHub, for the repo of the current folder's `origin`, through `gh` (signed in).

## Results

| Exit | Meaning | Do |
| --- | --- | --- |
| 0 | done | use the output |
| 1 | the host refused or failed | stderr says why; the caller decides whether to stop |
| 2 | wrong usage | a bug in the caller |
| 3 | this host does not support the operation | skip it, report it where the caller says, and carry on |

## Operations

| Operation | `codehost.sh` | Output |
| --- | --- | --- |
| `auth.check` | `auth` | exit 0 when signed in |
| `repo.name` | `repo name` · `repo full` | the repo's name, or `owner/name` |
| `file.permalink` | `permalink <sha> <path>` | a browser link to the file at that commit |
| `pr.list` | `pr list [--head <b>] [--base <b>] [--state open\|closed\|merged\|all] [--limit <n>]` | one line per PR, tab-separated, title last: `state number date head_oid head base title`. `state` is `MERGED`, `OPEN` or `CLOSED`; `date` the merge date when merged, else the creation date (ISO 8601). An empty field is `-` |
| `pr.view` | `pr view <n>` | `state base head_oid`, tab-separated |
| `pr.body` | `pr body <n>` | the description |
| `pr.create` | `pr create --base <b> --head <b> --title <t> --body-file <f> [--draft]` | the new PR's URL |
| `branch.policy` | `branch-policy <branch>` | JSON, report only: `source`, `requiredReviewers`, `requiredChecks[]`, `linearHistory`, `allowForcePush` |

`branch.policy` reads the rules in force on the branch from the repo's active rulesets; classic
branch protection is not read. It never changes a rule.
