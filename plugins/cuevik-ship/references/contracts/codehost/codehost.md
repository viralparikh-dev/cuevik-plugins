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

`codeHost.kind` in `.cuevik/config.json` on the default branch (config contract; `branching.md`) picks it:

| `codeHost.kind` | Code host | Needs |
| --- | --- | --- |
| absent, or `github` | GitHub, the repo of the current folder's `origin` | `gh` signed in |
| `azure-devops` | Azure Repos: `codeHost.repository` in `codeHost.organization` / `codeHost.project` | `az` with the `azure-devops` extension, signed in (`az login`) or `AZURE_DEVOPS_EXT_PAT` set; `jq` |

A step that writes the config before it reaches the default branch (cuevik-start's bootstrap or adopt) sets
`CUEVIK_CONFIG=<path to the file>` for the call; the file is read as it is, and an unreadable one
is an error, never a fallback to the default branch.

Org, project and repository names live only in the project's config, never in a plugin. Azure
Repos pairs only with an Azure Boards tracker (tracker core).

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
| `auth.check` | `auth` | exit 0 when signed in; otherwise stderr says how to sign in |
| `codehost.kind` | `kind` | `github` or `azure-devops` |
| `repo.name` | `repo name` · `repo full` | the repo's name, or `owner/name` (Azure Repos: `project/name`) |
| `file.permalink` | `permalink <sha> <path>` | a browser link to the file at that commit |
| `repo.view` | `repo view` | JSON: `exists`, `empty`, `defaultBranch` (or `null`), `url`. A missing Azure Repos repo is `{"exists": false, …}` with exit 0 |
| `repo.create` | `repo create` | Azure Repos: creates `codeHost.repository`, prints its git URL. GitHub: exit 3 (00-bootstrap runs `gh repo create`) |
| `repo.defaultBranch` | `repo default-branch <b>` | Azure Repos: makes `<b>` the default branch (needs *Edit policies* or project admin). GitHub: exit 3 |
| `pr.list` | `pr list [--head <b>] [--base <b>] [--state open\|closed\|merged\|all] [--limit <n>]` | one line per PR, tab-separated, title last: `state number date head_oid head base title`. `state` is `MERGED`, `OPEN` or `CLOSED` (Azure Repos: completed, active, abandoned); `date` the merge date when merged, else the creation date (ISO 8601). An empty field is `-` |
| `pr.view` | `pr view <n>` | `state base head_oid`, tab-separated |
| `pr.body` | `pr body <n>` | the description |
| `pr.create` | `pr create --base <b> --head <b> --title <t> --body-file <f> [--draft] [--work-item <id>]… [--delete-branch]` | the new PR's URL. `--work-item` (repeatable) links Azure Boards items on Azure Repos, and `--delete-branch` deletes the source branch when the PR completes; both are dropped on GitHub, where the body's `Fixes AB#<id>` line links an item and the repo's auto-delete setting removes the branch |
| `pr.checks` | `pr checks <n>` | Azure Repos: one line per policy evaluated on the PR, tab-separated: `status name` (`status` is Azure's: `queued`, `running`, `approved`, `rejected`, `broken`, `notApplicable`). GitHub: exit 3 |
| `pipeline.create` | `pipeline create --name <n> --yml-path <p> --branch <b>` | Azure Repos: the YAML pipeline `<n>` for this repo, reading `<p>` from `<b>`; reused when one has that name, else created without a first run. Prints its id. GitHub: exit 3 (00-bootstrap commits an Actions workflow) |
| `policy.addBuild` | `policy add-build --name <n> --pipeline-id <id> --branch <b>` | Azure Repos: a required (blocking) build-validation policy named `<n>` on `<b>`, which goes stale as soon as `<b>` is updated; reused when one has that name. Prints its id. Needs *Edit policies*. GitHub: exit 3 (00-bootstrap adds a ruleset) |
| `policy.removeBuild` | `policy remove-build --name <n> --branch <b>` | Azure Repos: deletes the build-validation policies named `<n>` on `<b>`; prints how many. Needs *Edit policies*. GitHub: exit 3 |
| `branch.policy` | `branch-policy <branch>` | JSON, report only: `source`, `requiredReviewers`, `requiredChecks[]`, `linearHistory`, `allowForcePush` |

`branch.policy` never changes a rule. On GitHub it reads the rules in force on the branch from the
repo's active rulesets (`source` `rulesets`); classic branch protection is not read. On Azure Repos
it reads the enabled, blocking branch policies (`source` `branch-policies`): `requiredReviewers`
from *Minimum number of reviewers*, `requiredChecks` from *Build* policies, `linearHistory` when
*Require a merge strategy* allows neither a merge commit nor rebase-and-merge. Force push is a
permission there, not a policy: `allowForcePush` is `null`.
