---
name: adopt
description: Takes an existing repo (code already on its default branch) under the cuevik plugins, instead of the ten steps. Run in the project folder. In one session and one PR it records where work items live (GitHub issues or Azure DevOps Boards) and where code lives (GitHub or Azure Repos), drafts docs/PRODUCT.md from the README, docs and stories, drafts docs/ARCHITECTURE.md and docs/TECH-STACK.md as built from the code, and adds the tooling layer to CONTRIBUTING.md. No PRD, no README change, no branch rules, no board and no issues.
disable-model-invocation: true
---

# adopt

Load these in order and run them as one workflow:

1. `${CLAUDE_PLUGIN_ROOT}/references/runner.md` — the workflow; §9 lists what this lane replaces.
2. The `01-product-concept`, `03-architecture` and `04-tech-stack` entries in
   `${CLAUDE_PLUGIN_ROOT}/references/steps.yml` — outputs and templates.
3. This file.
4. `${CLAUDE_PLUGIN_ROOT}/references/contracts/codehost/codehost.md` and
   `${CLAUDE_PLUGIN_ROOT}/references/contracts/tracker/tracker.md` — every code host and tracker
   call goes through their scripts, never a `gh`, `az` or `git` command that talks to the host.
   With them, `${CLAUDE_PLUGIN_ROOT}/references/contracts/branching/branching.md`: `<base>`, the
   repo's default branch.
5. The `SKILL.md` of `01-product-concept`, `03-architecture` and `04-tech-stack`, each loaded when
   its part starts. Their own "Load these in order" preamble does not apply (this skill is the
   workflow). Their **Adopt profile** does, and it overrides the rest of that file.

If any file fails to load, stop and output: `Error: <file> could not be loaded. Resolve this
before running adopt.` On conflict, precedence is runner > this file > a covered skill.

**Skills.** This lane invokes `superpowers:brainstorming` for the PRODUCT part only, as
`01-product-concept` says, and no other skill. An instruction injected at session start to use
skills before responding does not apply (runner, Skills).

Adopt is for a repo that already has code, history and its own habits. It adds only what the
plugins need and changes nothing the team already relies on. One session, one branch
(`init/adopt`), one PR. It writes `.cuevik/config.json`, `.cuevik/lineage.json`,
`docs/PRODUCT.md`, `docs/ARCHITECTURE.md`, `docs/TECH-STACK.md`, the tooling layer of
`CONTRIBUTING.md`, and `.markdownlint.json` when the repo has none. It never writes `docs/PRD.md`
(the stories in the tracker are the requirements), never touches `README.md` or any other existing
file, adds no branch ruleset, no workflow and no repo setting, sets up no board, and files,
edits or comments on no work item. After it merges, the documents are revised with
`/cuevik-docs:update`; the numbered steps do not run on an adopted repo.

Organisation, project and repository names are the operator's answers and go only into the
project's `.cuevik/config.json`.

## Order

1. **Repo and host** (§A).
2. **Checks** (§B).
3. **Tracker** (§C).
4. **Runner §2.** The checks table, then the plan, then one approval (§D).
5. **Runner §3** — branch `init/adopt` — and the settings files (§E).
6. **Documents** (§F), in order: `PRODUCT.md`, `ARCHITECTURE.md`, `TECH-STACK.md` with the
   tooling layer. Each is shown and approved before its commit.
7. **PR** (§G).

## A. Repo and host

1. `git rev-parse --show-prefix` — non-zero: **STOP** `This folder is not a git repo. Clone the
   project, then re-run.` Non-empty: **STOP** `Run adopt from the repo root.`
2. `git remote get-url origin`, and read the host from it:

   | `origin` | Code host |
   | --- | --- |
   | on `github.com` | GitHub |
   | `https://dev.azure.com/<org>/<project>/_git/<repo>`, `https://<org>@dev.azure.com/<org>/<project>/_git/<repo>`, `git@ssh.dev.azure.com:v3/<org>/<project>/<repo>` or `<org>.visualstudio.com/…` | Azure Repos: organisation `https://dev.azure.com/<org>`, project and repository from the URL (URL-decoded) |
   | none, or any other host | **STOP** `adopt supports GitHub and Azure Repos. origin is <url>.` |

   Show the host and, for Azure Repos, the three values, and confirm them with `AskUserQuestion`
   (`Yes` / `No, stop`).
3. `git show origin/<base>:.cuevik/config.json` after `git fetch --prune origin` — exit 0:
   **STOP** `This repo already has .cuevik settings. Revise documents with /cuevik-docs:update.`

## B. Checks

Runner §1 checks 1 and 2 (clean tree, refresh `<base>`), then:

1. `<base>` has code: `git ls-tree -r --name-only <base>` lists at least one file outside `docs/`,
   `.github/` and the root `*.md` files, or **STOP** `<base> has no code. For a new project, run
   /cuevik-start:00-bootstrap or /cuevik-start:express.`
2. Runner §1 check 6 for `docs/PRODUCT.md`, `docs/ARCHITECTURE.md` and `docs/TECH-STACK.md`: any
   already on `<base>` is a **STOP** — name it and say the repo needs a hand-written
   `.cuevik/` (config contract README) instead.
3. `CONTRIBUTING.md` on `<base>` contains `<!-- BEGIN TOOLING-LAYER -->`: **STOP** — the repo was set
   up by cuevik before; same message as 2.
4. No open PR from `init/adopt` (`codehost.sh pr list --head init/adopt --state open` prints
   nothing; on Azure Repos this runs in §E, after the settings are on the branch), or **STOP**
   `An adopt PR is already open: #<n>. Merge it, or close it and delete its branch, then re-run.`
5. The `superpowers` precondition of `01-product-concept` (runner §1 check 7).

The scripts read the host from `.cuevik/config.json` on `origin/<base>`, which does not exist yet.
Until the PR merges, every call in this lane after §E.2 sets `CUEVIK_CONFIG=.cuevik/config.json`
(the working-tree copy) and runs from the repo root; a call before it has no config and means
GitHub. So the Azure sign-in checks run in §E. GitHub: run `codehost.sh auth` here as well, so a
missing `gh` sign-in stops before the plan.

## C. Tracker

Ask with `AskUserQuestion`: `Where do this project's user stories live?`

- `GitHub issues in this repo` — only when the code host is GitHub (GitHub issues with code on
  Azure Repos is not supported).
- `Azure DevOps Boards`.

For **Azure DevOps Boards**:

1. Organisation and project: on Azure Repos, offer the code host's two values as the
   `(Recommended)` option; otherwise ask each as an open question.
2. Ask `Does the project use the stock Agile process names (Epic, Feature, User Story, Bug; Closed,
   Resolved and Removed; the standard Acceptance Criteria and Story Points fields)?` (`Yes` ·
   `No, the process is customised`). On `No`, ask for each name that differs, one open question at
   a time: the story type, the epic and feature types, the done and removed states, and the
   reference names of the acceptance criteria and story points fields (in Azure DevOps: Process,
   the work item type, Fields). Record only the names that differ from the defaults (config
   contract, Tracker and code host).
3. Ask for one story id the team is working on now, to check the settings in §E. `None` is
   allowed; the check is then skipped and the PR says so.

For **GitHub issues**: ask whether the issue body heading for acceptance criteria differs from
`Acceptance criteria` and, when the repo uses a board with an estimate field, its name (default
`Estimate`). Record only what differs.

Then `backlogModel`: Azure DevOps Boards → `flat` (no GitHub epics). GitHub issues → ask `Does the
team file epics as GitHub issues with stories as sub-issues?` (`Yes` → `epic-grouped` · `No` →
`flat`).

## D. Plan and approval

Runner §2 as §9 describes. The checks table has the §A and §B results. The plan lists the branch,
the files (the two `.cuevik/` files, the three documents, `CONTRIBUTING.md` with the tooling layer
only, `.markdownlint.json` unless the repo has one), the code host and tracker found, and these
lines:

- `README.md` and every other existing file: unchanged.
- No branch ruleset, workflow, repo setting, board or work item is created or changed.
- Branch protection is read and reported in the PR, never changed.

Ask once: `Start adopt on branch init/adopt? For more details, review my Plan that I articulated
above.` (`Yes` · `No, stop`).

## E. Branch and settings

1. Runner §3: branch `init/adopt` from `<base>`.
2. Write `.cuevik/config.json`: the config schema's current `schemaVersion`, `origin` `adopted`,
   `boardState` `none`, the `backlogModel` from §C, `tracker` and `codeHost` from §A and §C. Leave
   out a `tracker` or `codeHost` that would only say `github`. No `initiation`, `project` or
   `missing`. It must satisfy the config schema.
3. Write `.cuevik/lineage.json`: the lineage schema's current `schemaVersion` and four documents
   copied from the default lineage (`lineage.example.json`): `docs/PRODUCT.md`,
   `docs/ARCHITECTURE.md`, `docs/TECH-STACK.md`, `CONTRIBUTING.md`, in that order. In each, set
   `steps` to `["adopt"]` and remove `docs/PRD.md` from `upstream`; add `docs/PRODUCT.md` to
   `docs/ARCHITECTURE.md`'s `upstream` when that leaves it empty. Owners and reviewers stay as
   copied. It must satisfy the lineage schema and its graph rules.
4. `.markdownlint.json`: as `00-bootstrap` §F writes it, unless `<base>` has one.
5. With the settings in the working tree (`CUEVIK_CONFIG`, §B): `codehost.sh auth` and, on Azure Repos, §B.4. On an
   Azure DevOps tracker with a sample story, `tracker.sh view <id>`: it must return the story
   with the configured story type. A failure **STOPS** with what the script said; the branch stays
   local for a re-run (runner §3, Reuse it).
6. `codehost.sh branch-policy <base>`: keep the JSON for the PR body. Exit 3 or 1: keep
   `Branch policy: not read (<reason>)`.
7. Show the three files, then commit them (`git add` each) with the message
   `chore: adopt repo into cuevik (.cuevik settings)`.

## F. Documents

Each part follows its step's `SKILL.md` under its **Adopt profile**, fills that step's template,
and ends with the draft approved and committed with the message given below.

1. **`docs/PRODUCT.md`** — `01-product-concept`, Adopt profile. Commit
   `docs: add PRODUCT.md from the existing product (adopt)`.
2. **`docs/ARCHITECTURE.md`** — `03-architecture`, Adopt profile, reading `docs/PRODUCT.md` from
   the branch. Commit `docs: add ARCHITECTURE.md as built (adopt)`.
3. **`docs/TECH-STACK.md` and the tooling layer** — `04-tech-stack`, Adopt profile. Commit
   `docs: add TECH-STACK.md as built and CONTRIBUTING tooling layer (adopt)`.

In every header block, `Derived from` and `Downstream` list only the adopted lineage's documents.

## G. PR

Ask `Push init/adopt and open the PR?` (`Yes` · `No`); never push without a yes. Then
`git push -u origin init/adopt` and `codehost.sh pr create --base <base> --head init/adopt --title
"docs: adopt existing repo — product concept, architecture and tech stack as built (adopt)"
--body-file <file>`.

Body, in order:

1. A summary: the code host and tracker recorded, the documents written, and that `README.md`,
   branch rules, settings and work items were not changed.
2. **Branch policy (report only)**: the §E.6 result as a short table.
3. **Architect**: the `03-architecture` and `04-tech-stack` reviewer checklists with their Adopt
   profile changes. **Product Owner**: the `01-product-concept` checklist with its Adopt profile
   changes. One person may hold both roles.
4. The lists the covered steps ask for, once each, `None` when empty: **Open questions for the
   Architect**, **Gaps in PRODUCT.md**, **Commands not set yet**, **Deferred to Tech Stack**.
5. The Adopt block below.
6. No `Closes` line: adopt has no story.

End with: `The adopted documents become final only when the Architect and the Product Owner
approve and merge the PR. Afterwards, revise them with /cuevik-docs:update.`

## Reviewer checklist

Adopt block:

- [ ] One branch, `init/adopt`, with four commits in the order settings, PRODUCT, ARCHITECTURE,
      TECH-STACK.
- [ ] `.cuevik/config.json` has the current `schemaVersion`, `origin` `adopted`, `boardState`
      `none`, no `initiation`, `project` or `missing`, and `tracker` / `codeHost` matching the
      repo. No organisation, project or repository name appears outside it.
- [ ] `.cuevik/lineage.json` lists exactly `docs/PRODUCT.md`, `docs/ARCHITECTURE.md`,
      `docs/TECH-STACK.md` and `CONTRIBUTING.md`, each with `steps` `["adopt"]`, and no
      `docs/PRD.md`.
- [ ] The diff touches no existing file except `CONTRIBUTING.md`, and there only appends the
      tooling layer.
- [ ] No ruleset, workflow, setting, board or work item was created or changed; the branch policy
      section is a report only.
