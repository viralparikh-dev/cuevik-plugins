# Cuevik Plugins

**From empty repo to merged PR: Claude drafts each step, you approve it.**

Cuevik Plugins turn project delivery into a sequence of numbered steps, each one a Claude Code command that runs inside your own repository. One plugin starts a project from an empty repo, one ships work an issue at a time through to a merged code PR, and one keeps the source-of-truth documents aligned throughout. A step's PR cannot merge until the previous step's PR has merged, so work only moves forward once it has been reviewed.

| Plugin | Use it to | Version |
| --- | --- | --- |
| `cuevik-start` | Take an empty repo to a clean, governed, build-ready state: contributing rules, product concept, PRD, architecture, tech stack, test strategy, AI tool guide, README and backlog; the lean `express` path for an MVP; or `adopt` for an existing repo (GitHub or Azure Repos, stories in GitHub or Azure DevOps Boards) | 0.9.0 |
| `cuevik-ship` | Ship one issue at a time: brainstorm → requirements → backlog → intent → spec → plan → code PR | 0.12.0 |
| `cuevik-docs` | Audit source-of-truth docs for drift and update them through a PR. Both plugins depend on it | 0.6.2 |
| `cuevik-deck` | Turn a Statement of Work into a project kickoff deck: discovery questionnaire → reviewed brief → PowerPoint, Google Slides or Claude Design Slides. Standalone, no repo | 0.5.0 |

## Prerequisites

- [GitHub CLI](https://cli.github.com) (`gh`), signed in (`gh auth login`); add the `project` scope to use a project board: `gh auth refresh -s project`
- A bash shell for the commands Claude Code runs (on Windows, [Git for Windows](https://gitforwindows.org) provides it): `cuevik-start` and `cuevik-ship` run bash scripts that ship with the plugins
- A GitHub account. `/cuevik-start:00-bootstrap` creates the repo if it is missing, and a Projects board if you want one, after you confirm each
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
```

## Versioning

Each plugin is versioned independently. A plugin's `version` in its `plugin.json` follows [semver](https://semver.org) and is bumped only when that plugin's own installable behaviour changes — documentation-only edits (READMEs, guides) do not bump it. As a result the three plugins can sit at different versions at the same time; that is expected, not drift. The authoritative version for any plugin is the `version` field in its `plugin.json`.

CI enforces the bump on every pull request (`scripts/check-version-bump.py`): Claude Code detects a plugin update by its version, so a change merged without one never reaches the users who already installed the plugin.

The repository git tag (`vX.Y.Z`) marks a repo-wide release milestone — the state of the whole marketplace at a point in time — not an assertion that every plugin is at that number. The Version column in the plugin table above lists each plugin's current `plugin.json` version.

Cutting a release: the plugins are already bumped, one pull request at a time. Check that the Version column in the plugin table and the guides match each `plugin.json` (`python docs/guides/build_docs.py --release`), then tag the repo.

## License

© 2026 Viral Parikh. All rights reserved. See [LICENSE](LICENSE).
