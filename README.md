# Cuevik Plugins

**From empty repo to merged PR: Claude drafts each step, you approve it.**

Cuevik Plugins turn project delivery into a sequence of numbered steps, each one a Claude Code command that runs inside your own repository. One plugin starts a project from an empty repo, one ships work an issue at a time through to a merged code PR, and one keeps the source-of-truth documents aligned throughout. A step's PR cannot merge until the previous step's PR has merged, so work only moves forward once it has been reviewed.

| Plugin | Use it to | Version |
| --- | --- | --- |
| `cuevik-start` | Take an empty repo to a clean, governed, build-ready state: contributing rules, product concept, PRD, architecture, tech stack, test strategy, AI tool guide, README and backlog; the lean `express` path for an MVP; or `adopt` for an existing repo (GitHub or Azure Repos, stories in GitHub or Azure DevOps Boards). `init` picks the right one | 0.11.1 |
| `cuevik-ship` | Ship one issue at a time: brainstorm → requirements → backlog → intent → spec → plan → code PR. `init` sets up a developer's machine; `ready` checks a story before development | 0.15.2 |
| `cuevik-docs` | Audit source-of-truth docs for drift and update them through a PR. `cuevik-start` and `cuevik-ship` depend on it | 0.7.0 |
| `cuevik-deck` | Turn a Statement of Work into a project kickoff deck: discovery questionnaire → reviewed brief → PowerPoint, Google Slides or Claude Design Slides. Standalone, no repo | 0.5.1 |

## Start here

1. **Init:** `/cuevik-start:init` asks where your stories live (GitHub Issues or Azure DevOps Boards) and where your code lives (GitHub or Azure Repos), and writes `.cuevik/config.json`.
2. **Set up**, one lane: a new project runs `00`–`09` or `express`; an existing repo runs `adopt`.
3. **Ready** (Product Owner, optional): `/cuevik-ship:ready` checks a story before development.
4. **Ship:** each developer runs `/cuevik-ship:init` once, then `/cuevik-ship:01-brainstorm` for a new idea (GitHub Issues, not on an adopted repo), or `/cuevik-ship:04-plan-intent AB#123` (or `#123`) for an existing story.

Supported setups: GitHub Issues + GitHub code, Azure DevOps Boards + GitHub code, Azure DevOps Boards + Azure Repos. Full guides: [Overview](docs/guides/Cuevik-Plugins_Overview.md) and [Walkthrough](docs/guides/Cuevik-Plugins_Walkthrough.md).

## Prerequisites

- [GitHub CLI](https://cli.github.com) (`gh`), signed in (`gh auth login`); add the `project` scope to use a project board: `gh auth refresh -s project`
- A bash shell for the commands Claude Code runs (on Windows, [Git for Windows](https://gitforwindows.org) provides it): `cuevik-start` and `cuevik-ship` run bash scripts that ship with the plugins
- A GitHub account. `/cuevik-start:00-bootstrap` creates the repo if it is missing, and a Projects board if you want one, after you confirm each
- For Azure DevOps Boards or Azure Repos: the [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli) with the DevOps extension (`az extension add --name azure-devops`), signed in with `az login` or `AZURE_DEVOPS_EXT_PAT` set, and `jq`
- A local Claude Code session. Cloud sessions cannot reach GitHub Projects, so a cloud session sets up no board
- The `superpowers` plugin from the official Claude marketplace (`claude-plugins-official`): `cuevik-start` installs it as a dependency, and `/cuevik-start:01-product-concept` runs its brainstorming skill for the interview
- Read access to this repository (it is private)

## Install

In Claude Code:

```text
/plugin marketplace add anthropics/claude-plugins-official
/plugin marketplace add viralparikh-dev/cuevik-plugins
/plugin install cuevik-start@cuevik-plugins
/plugin install cuevik-ship@cuevik-plugins
/plugin install cuevik-deck@cuevik-plugins
```

`cuevik-docs` installs with either of the first two. `cuevik-deck` stands alone: install it only for kickoff decks.

## Versioning

Each plugin is versioned independently. A plugin's `version` in its `plugin.json` follows [semver](https://semver.org) and is bumped only when that plugin's own installable behaviour changes — documentation-only edits (READMEs, guides) do not bump it. As a result the four plugins can sit at different versions at the same time; that is expected, not drift. The authoritative version for any plugin is the `version` field in its `plugin.json`.

CI enforces the bump on every pull request (`scripts/check-version-bump.py`): Claude Code detects a plugin update by its version, so a change merged without one never reaches the users who already installed the plugin.

The repository git tag (`vX.Y.Z`) marks a repo-wide release milestone — the state of the whole marketplace at a point in time — not an assertion that every plugin is at that number. The Version column in the plugin table above lists each plugin's current `plugin.json` version.

Cutting a release: the plugins are already bumped, one pull request at a time. Check that the Version column in the plugin table and the guides match each `plugin.json` (`python docs/guides/build_docs.py --release`), then tag the repo.

## Checks

CI runs the checks in `.github/workflows/checks.yml`. To run them locally you need Python with `scripts/requirements.txt`, and `jq` for the shell tests (`scripts/test-*.sh`): their `gh` stub runs each `--jq` expression through it.

## License

© 2026 Viral Parikh. All rights reserved. See [LICENSE](LICENSE).
