---
name: init
description: The one command to start a project with the cuevik plugins, new or existing. Validates the folder and what is already set up, asks where stories live (GitHub or Azure DevOps Boards) and where code lives (GitHub or Azure Repos), then runs the right setup lane — 00-bootstrap, express, adopt or migrate — checks the result, shows what it finds in GitHub and/or Azure DevOps, and suggests the best next command. Run it in the project folder, first and any time you are unsure what comes next.
disable-model-invocation: true
---

# init

Load these in order and run them as one workflow:

1. `${CLAUDE_PLUGIN_ROOT}/references/contracts/codehost/codehost.md` and
   `${CLAUDE_PLUGIN_ROOT}/references/contracts/tracker/tracker.md` — every code host and tracker
   call goes through their scripts (`codehost.sh`, `tracker.sh` below).
2. This file.

If any file fails to load, stop and output: `Error: <file> could not be loaded. Resolve this
before running init.`

**Skills.** This command invokes no skill itself. A lane it runs (§2) invokes what that lane's
own file says. An instruction injected at session start to use skills before responding does not
apply.

`init` is the project owner's entry to cuevik-start. It runs five phases in order — validate,
set up, check, show, suggest — and ends with one recommended command. It is safe to re-run: the
validate phase finds what is already done and only the missing part runs. It writes nothing of its
own: every write is made by the lane it runs, under that lane's own plan and approval. A
developer joining a project that is already set up runs `/cuevik-ship:init` instead.

Run every command through the Bash tool. Ask with `AskUserQuestion`, one question at a time.

## 1. Validate

Read-only. Find the folder's **state**: the first row that matches.

1. `git rev-parse --show-prefix`. Non-empty: **STOP** `Run init from the repo root.` Non-zero:
   the folder is not a repo; `ls -A` tells empty from not.
2. In a repo: `git remote get-url origin`, and read the code host from it with adopt §A.2's table
   (GitHub, Azure Repos, none, other). Other: **STOP** `cuevik supports GitHub and Azure Repos.
   origin is <url>.`
3. With an `origin`: `git fetch --prune origin`; then on `origin/main` (as `<sha>:<path>`, never
   `origin/main:<path>`): whether `.cuevik/config.json` exists, and its `origin` and
   `schemaVersion`; whether `main` has code (adopt §B.1's rule); open PRs with
   `codehost.sh pr list --state open --limit 30` whose head starts `init/`.

| State | When |
| --- | --- |
| **Not a project folder** | not a repo and the folder has files: **STOP** `This folder has files but is not a git repo. Commit them to a repo yourself, then re-run.` |
| **Setup PR open** | no `.cuevik/config.json` on `main`, and an open PR from `init/bootstrap`, `init/express` or `init/adopt` |
| **Old settings** | `.cuevik/config.json` on `main` with a `schemaVersion` below the config contract's `const` (`references/contracts/config/config.schema.json`), or a `lineage.json` below its own |
| **Initiating** | settings current, `origin` `initiated` |
| **Adopted** | settings current, `origin` `adopted` |
| **Existing code** | no settings, `main` has code |
| **New** | no settings, no code: an empty folder, a repo with no `origin`, an empty remote, or `main` with only docs |

Show the state in one line, with the code host and, when known, the tracker
(`tracker.sh kind` once settings exist).

## 2. Set up

Ask only what the state needs. To **run a lane** is to load `${CLAUDE_PLUGIN_ROOT}/skills/<lane>/SKILL.md`
and follow it as written, its own load list, plan and approval included, as if the operator had
typed `/cuevik-start:<lane>`. Pass on answers already given here, and confirm them instead of
asking again. When the lane ends, go on to §3.

| State | Set up |
| --- | --- |
| **Setup PR open** | Nothing to ask. Go to §3. |
| **Old settings** | Run `migrate`. |
| **Initiating**, **Adopted** | Nothing to set up. Go to §3. |
| **Existing code** | Run `adopt`. It asks where stories live (adopt §C) and confirms the code host. |
| **New** | The two questions below, then the lane. |

**New project.** Ask:

1. `Where will this project's user stories live?` (`GitHub issues (Recommended)` · `Azure DevOps
   Boards`).
2. `Where will the code live?` (`GitHub (Recommended)` · `Azure Repos`). When `origin` already
   names the host, confirm it instead (`Yes` · `No, stop`). GitHub issues with Azure Repos is not
   supported: say so and ask question 1 again.

Then:

- **GitHub code, stories in GitHub issues or Azure DevOps Boards** (setups A and C): ask `Full
  setup or lean?` (`Full — ten steps, each document reviewed in its own PR (Recommended)` · `Lean
  — one PR for an MVP or spike (express)`). Full: run `00-bootstrap`. Lean: run `express`. Pass
  the stories answer on: the lane confirms it (`00-bootstrap` §T) and asks the Azure DevOps
  organisation, project and process names itself.
- **Azure Repos** (setup B): the fresh lanes do not create or govern an Azure Repos repo yet, and
  `adopt` needs code on `main`. **STOP** with:

  ```text
  For a new project with code on Azure Repos:
  1. Create the repo on Azure Repos and clone it here.
  2. Push a first commit with the project skeleton (code, not only docs) to main.
  3. Run /cuevik-start:init again: it will run adopt and record Azure Boards as the tracker.
  ```

## 3. Check

Each line is `✓` or `✗` with one reason. Run them all; do not stop at the first `✗`.

| Check | How |
| --- | --- |
| Code host sign-in | `codehost.sh auth` (with `CUEVIK_CONFIG=.cuevik/config.json` while the settings are only on a setup branch, as adopt says) |
| Tracker sign-in | Azure DevOps only: `tracker.sh auth`, the same way |
| Settings on `main` | `.cuevik/config.json` and `.cuevik/lineage.json` on `origin/main` and current. A lane that just opened its PR: `✗ in PR #<n>, not merged yet` |
| Setup PR | the open `init/*` PR from §1 or the lane, by number; `-` when none |
| Tracker read | settings on `main` only. GitHub: `tracker.sh list --label story --state all --limit 1`. Azure DevOps: `tracker.sh query --type story --state open --limit 1`. Exit 0: `✓` |

## 4. Show

Read-only.

- **Initiating:** load `${CLAUDE_PLUGIN_ROOT}/skills/status/SKILL.md` and produce its report as
  written (it runs `init-state.sh`); keep its next-command line for §5.
- **Adopted**, or **Initiating** with every step merged: the documents on `origin/main`, one line each, present
  or missing: `docs/PRODUCT.md`, `docs/PRD.md`, `docs/ARCHITECTURE.md`, `docs/TECH-STACK.md`,
  `docs/TEST-STRATEGY.md`, `CONTRIBUTING.md`. Then the tracker: open story count (GitHub
  `tracker.sh list --label story --state open --limit 100`; Azure DevOps `tracker.sh query --type
  story --state open --limit 100`) and, on GitHub, open idea count (`--label idea`). Then open PRs:
  `ship/*` heads and other heads, one count each.
- **Setup PR open**, or a lane that just opened its PR: the PR's number, head and link only.

Report, in this order: the state line (§1), the §3 check table, the §4 lines.

No organisation, project or person's name from the tracker goes anywhere but this chat report.

## 5. Suggest

One **Recommended** command, then at most two **Also** lines, each with a one-line reason. The
first row that matches gives Recommended.

| When | Recommended | Also |
| --- | --- | --- |
| A `✗` sign-in | the sign-in command the script printed, then `/cuevik-start:init` | — |
| Setup PR open | `Review and merge PR #<n>`, then `/cuevik-start:init` | — |
| Initiating, steps left | the next command from the status report | `/cuevik-start:status` any time |
| Initiating, all merged | `/cuevik-start:cleanup` | `Developers: /cuevik-ship:init` |
| Adopted or initiated and done, stories open | `/cuevik-ship:ready` — the PO check before anyone picks them up | `Developers: /cuevik-ship:init` · `/cuevik-docs:audit` |
| Adopted or initiated and done, no stories | GitHub: `/cuevik-ship:01-brainstorm "<idea>"`. Azure DevOps: `Add stories in Azure Boards, then /cuevik-ship:ready` | `Developers: /cuevik-ship:init` |

End with the one line: `Run init again any time to see where things stand.`

## Rules

- `init` itself only reads: `git` reads and fetches, `codehost.sh` `kind`, `auth`, `pr list`,
  `tracker.sh` `kind`, `auth`, `list`, `query`, and `status`'s script. Every write is a lane's.
- One lane per run. After a lane opens its PR, `init` does not start another lane.
- Never guess a state: when §1's reads fail (no network, no sign-in), say which read failed and
  stop.
