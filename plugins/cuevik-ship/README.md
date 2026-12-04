# cuevik-ship

The daily delivery loop for repos set up with `cuevik-start`: idea, requirements, backlog, intent, spec, plan, executed PR. One issue per worktree, one step per session, one approval per step. Part of [cuevik-plugins](../../README.md).

## Commands

| Command | Does | PR to |
|---|---|---|
| `/cuevik-ship:init` | **Start here.** Validates the project, sets up sign-in and the worktree root, shows your work in flight and the open stories (GitHub or Azure DevOps), and suggests the next command. Read-only | none |
| `/cuevik-ship:01-brainstorm` | Explores an idea or existing issue; approve or reject | `ship/<n>-<slug>/issue` |
| `/cuevik-ship:02-audit-prd` | Checks the idea against PRODUCT and PRD, ratifies requirements | the default branch |
| `/cuevik-ship:03-create-backlog` | Files the epic and stories as GitHub issues | none |
| `/cuevik-ship:04-plan-intent` | `intent.md`: problem and scope | `ship/<n>-<slug>/issue` |
| `/cuevik-ship:05-design-spec` | `spec.md`: behaviour, data, rules, tests | `ship/<n>-<slug>/issue` |
| `/cuevik-ship:06-build-plan` | `plan.md`: ordered tasks | `ship/<n>-<slug>/issue` |
| `/cuevik-ship:07-execute-plan` | Builds the plan, reviews the diff with Claude Code's built-in `code-review`, opens the code PR (`Closes #<n>`, or `Fixes AB#<n>`) | the default branch |
| `/cuevik-ship:ready [<id>… \| --iteration … \| --area … \| --state …]` | Product Owner check before development: per story Ready, Needs work or Blocked, with suggested rewrites of weak acceptance criteria. Read-only, GitHub issues or Azure DevOps Boards | none |
| `/cuevik-ship:cleanup <n>` | Removes the worktree and local branches, archives the issue branch as a tag | none |

Files under `docs/ship/<n>-<slug>/` live on the issue's own branch and never reach the repo's default branch.

**Stories in Azure Boards.** With `tracker.kind` `azure-devops` in `.cuevik/config.json`, start from an existing story: `/cuevik-ship:04-plan-intent AB#123`. Azure Boards is read: nothing is written back to it, so `01`–`03` (which create and edit issues) work only with GitHub Issues.

**Adopted repos.** A repo set up by `/cuevik-start:adopt` (`origin` `adopted`) has no `docs/PRD.md`: its stories are the requirements. `01`–`03` stop there; file the idea as a story issue and start at `/cuevik-ship:04-plan-intent #123`. A document the steps read that the repo lacks is skipped, never invented.

**Code in Azure Repos.** With `codeHost.kind` `azure-devops`, the issue-branch PRs and the code PR open on Azure Repos, and the code PR links the story (`Fixes AB#<n>`).

Either Azure option needs the Azure CLI with the `azure-devops` extension (signed in with `az login`, or `AZURE_DEVOPS_EXT_PAT` set), and `jq`.

## Install

```text
/plugin marketplace add viralparikh-dev/cuevik-plugins
/plugin install cuevik-ship@cuevik-plugins
```

The repository is private: you need read access and git credentials on your machine (`gh auth login`, then `gh auth setup-git`).

## Requirements

A repo set up with `/cuevik-start:init` (it reads `.cuevik/config.json`), `gh` (with the `project` scope when the repo has a board) for GitHub, `az` and `jq` for Azure DevOps, a local Claude Code session. Depends on `cuevik-docs`. Optional plugin setting `worktree_root`: the folder where each issue's worktree is created.

## Status

Built, not yet run live. Azure DevOps support is tested only against a stand-in for the Azure CLI.

Full guide: [Walkthrough](../../docs/guides/Cuevik-Plugins_Walkthrough.md).
