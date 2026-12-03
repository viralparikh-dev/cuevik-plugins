# Cuevik Plugins — Walkthrough

**Plugins:** cuevik-start 0.13.0, cuevik-ship 0.17.2, cuevik-docs 0.7.0, cuevik-deck 0.5.1  ·  **Marketplace:** cuevik-plugins  ·  **Author:** Viral Parikh

Claude Code plugins for a dev team that builds with AI. They take a project, new or already running, from setup to a merged code PR, in four steps: init, set up, ready and ship. They work in three setups: A, stories and code on GitHub; B, stories and code on Azure DevOps; C, stories in Azure DevOps Boards with code on GitHub. Claude drafts each document and change, and a person approves it before it counts.

---

## 1. What you get

### Cuevik Start

Set a project up once. One command asks where your user stories and code live, then runs the right setup: ten guided steps or a lean version for a new project, or one step that takes an existing project on and documents it from its code.

### Cuevik Ship

Deliver one user story at a time, from idea or existing story to reviewed code: intent, design, plan and build, each approved before the next starts.

### Cuevik Docs

Keep the documents that define the project honest: audit them for gaps, contradictions and repeats, and change any of them through the same review.

### Cuevik Deck

Turn a Statement of Work into a project kickoff deck, through a discovery questionnaire and a reviewed brief.

## 2. Built for small teams

Small teams and solo developers. On a team this size, one person is usually the Product Owner, the Architect and the team lead, and switches between those hats during the day.

- **Roles, not people.** Every document has an owner role and reviewer roles: the Product Owner owns what gets built, and the Architect owns how. They are hats, not accounts. One person can hold all of them.
- **Self-review is the approval.** GitHub does not let you approve your own PR, and on any host an approval from yourself proves little. When you hold every role, your own review is the gate: wait a few hours (ideally a day), read the PR against its reviewer checklist, then merge. Change hats on purpose.
- **Nothing happens without a yes.** Before a command creates a branch, writes a file, files an issue or pushes, it shows what it checked and waits for your explicit `yes`.
- **One step, one session, one PR.** Run each command in a new Claude Code session. The exceptions: `04-tech-stack` may run in the same session as `03-architecture` (still two PRs), and `express` and `adopt` do several steps' work in one session. Each step works on its own branch and opens one PR. Nothing is committed to `main` directly.
- **Merged means final.** A document or a step counts only once its PR is merged.

### How it helps your team

- **Decisions before code.** An AI assistant writes code from whatever it is given. Here setup writes down and approves the decisions first: the product concept, and the requirements, architecture and tech stack that its lane covers. Every later step reads them, so the code follows decisions the team signed off.
- **A person approves every change.** Claude drafts. Nothing is filed, committed or pushed without an explicit yes, and every document and code change lands through a reviewed PR. The code PR also gets a mandatory code review before it goes up.
- **One rulebook for every AI assistant.** The full setup writes the project's AI coding rules once, plus the instruction file each assistant the team uses reads, so every assistant works to the same conventions, tests and boundaries.
- **A story you can trace to its code.** Each story moves through intent, design, plan and code, each a small PR linked to the story, and the code PR closes it. The project's documents stay true through audits and reviewed updates.

### Terms used in this guide

| Term | Meaning |
|---|---|
| Hat, role | Product Owner (what gets built) or Architect (how). A role, not a GitHub or Azure DevOps account: one person can wear both. |
| Owner, reviewers | Each document has one owner role, which drafts it with Claude, and reviewer roles, which approve its PR. See [Who owns which document](#15-who-owns-which-document). |
| Setup A, B, C | Where stories and code live: all on GitHub; all on Azure DevOps; Azure Boards and GitHub Repo. See [Supported setups](#3-supported-setups). |
| Lane | The one way a project is set up: the full setup, `express` or `adopt`. |
| Step | One numbered command, run in its own session (`04-tech-stack` may share `03-architecture`'s). Most end in one PR; ship `03-create-backlog` files issues instead. |
| Express | The lean lane for an MVP or spike: the work of steps `00`, `01`, `02` and `08` in one session and one PR. In any setup. |
| Adopt | The lane for a project that already has code: it documents the project from its code in one PR, in any setup. |
| Story | What `cuevik-ship` delivers, one at a time: a GitHub issue (`#123`) or an Azure Boards work item (`AB#123`). |
| Issue branch | `ship/<n>-<slug>/issue`, the story's own branch. It holds the story's working files (`intent.md`, `spec.md`, `plan.md`) under `docs/ship/<n>-<slug>/` and is never merged to `main`. |
| Worktree | A separate git checkout for each story, so several stories can be in flight at once without switching branches. |
| References | A block in a GitHub issue's description that links the story's files and PRs. Every ship command refreshes it, so do not edit it. On Azure Boards it is shown in each step's report instead. |
| `.cuevik/config.json` | The project's settings: where stories and code live and, on GitHub, the project board. The setup lane writes it. |
| Lineage | `.cuevik/lineage.json`: each document's owner, reviewers and the documents it is built from. `cuevik-docs` uses it to decide who approves a change and what else to review. |
| Frozen document | A point-in-time snapshot that is never updated, such as `docs/BACKLOG.md`. After setup, the stories themselves are the backlog. |
| `main` ruleset | The GitHub rule `00-bootstrap` sets on `main`: changes land only through PRs, and setup PRs merge in step order. `cleanup` offers to relax it after `09-finalize`. |

---

## 3. Supported setups

`init` asks two questions: where do the user stories live, and where does the code live? The answers pick one of three setups. Every later command reads them, so the ship commands are the same in all three.

### All on GitHub

User stories in GitHub issues, with an optional project board. Code on GitHub.

### All on Azure DevOps

User stories in Azure DevOps Boards. Code in Azure Repos.

### Azure Boards and GitHub Repo

User stories in Azure DevOps Boards. Code on GitHub.

| | A. All on GitHub | B. All on Azure DevOps | C. Azure Boards + GitHub Repo |
|---|---|---|---|
| Fresh project | The full setup, or `express` | The full setup, or `express` | The full setup, or `express` |
| Existing project | `adopt` | `adopt` | `adopt` |
| Ship starts at | `04-plan-intent #123`. A new idea: `01-brainstorm` on a fresh project; on an adopted one, file it as a story issue first | `04-plan-intent AB#123` | `04-plan-intent AB#123`. A new idea: `01-brainstorm` on a fresh project |
| Story closes by | `Closes #123` in the code PR | The code PR's linked work item, when the PR completes with *Complete associated work items* ticked | `Fixes AB#123` in the code PR, when the Azure Boards app for GitHub is connected to the repo |

- **Azure Boards gets the same writes as GitHub issues.** Labels become tags, comments become discussion comments, and text is written as Markdown. The References block is not written into a work item yet; each step shows it in its report and PR.
- **Adopted projects have no PRD.** `adopt` treats the stories in the tracker as the requirements and never writes `docs/PRD.md`. So on an adopted project, in any setup, ship starts at `04-plan-intent`: `01`, `02` and `03`, which work on the PRD, stop and say so.
- **Agile process.** Azure Boards support is built for the Agile process, including an inherited copy of it. Renamed work item types, states and fields go in the project's own settings (see [Step 1: init](#5-step-1-init)).
- **Not supported:** GitHub issues with code on Azure Repos. `init` says so and asks again.
- **Organisation, project and repository names** go only in the project's `.cuevik/config.json`, never in the plugins.

---

## 4. The whole cycle

![The whole cycle: kickoff deck, then init, set up, ready and ship, with Cuevik Docs alongside](img/overview-cycle.svg)

Every step ends in a change a person approves. Nothing happens without a yes, and nothing counts until it is approved. Stories in Azure DevOps Boards get the same writes as GitHub issues, and the finished code closes them.

Who runs each step, and how often:

| Step | Hat | Command | How often |
|---|---|---|---|
| 1. Init | Whoever sets the project up, then each developer | `/cuevik-start:init`, then `/cuevik-ship:init` | Once per project, then once per developer machine |
| 2. Set up | Architect and Product Owner | One lane: the full setup, `express` or `adopt` | Once per project |
| 3. Ready | Product Owner | `/cuevik-ship:ready` | Optional, before stories are picked up |
| 4. Ship | Developer | `01-brainstorm` for a new idea (fresh project, not adopted), or `04-plan-intent` for an existing story | Once per story |

Kickoff and Docs sit outside the four steps; see section 9.

### A new project

![New project: init, then the full setup or Express in any setup; then ready and ship](img/flow-new-project.svg)

### An existing project

![Existing project: init reads what is there; adopt, migrate or carry on; then ready and ship](img/flow-existing-project.svg)

Not sure where you are? Run `/cuevik-start:init` (project) or `/cuevik-ship:init` (developer). Both read what is already there and name one next command.

---

## 5. Step 1: init

### Install and prerequisites

Install, in Claude Code:

```text
/plugin marketplace add anthropics/claude-plugins-official
/plugin marketplace add viralparikh-dev/cuevik-plugins
/plugin install cuevik-start@cuevik-plugins
/plugin install cuevik-ship@cuevik-plugins
/plugin install cuevik-deck@cuevik-plugins
```

`cuevik-deck` stands alone: install it only for kickoff decks. `cuevik-docs` installs with the first two, because both depend on it. `cuevik-start` also installs `superpowers` from the official Claude marketplace (the first line): `01-product-concept` uses its brainstorming skill. Skip that line if `/plugin marketplace list` already shows `claude-plugins-official`. The marketplace repository is private for now, so you need read access to it.

What each setup needs on your machine:

| Needed for | What |
|---|---|
| Every setup | A local Claude Code session, run in the project folder. `git`. A bash shell: on Windows, [Git for Windows](https://gitforwindows.org). |
| GitHub, for stories or code | [GitHub CLI](https://cli.github.com) signed in: `gh auth login`. For a GitHub Projects board, add the scope: `gh auth refresh -s project`. Admin rights on the repo for `00-bootstrap` and `express`. |
| Azure DevOps, for stories or code | The Azure CLI with the DevOps extension: `az extension add --name azure-devops`. Signed in with `az login`, or `AZURE_DEVOPS_EXT_PAT` set. And `jq`. |

Cloud sessions cannot reach GitHub Projects, so set up a board from a local session.

### Set up the project: /cuevik-start:init

Run it in the project folder, whether the folder is empty or the project already has years of code. It works out where the project stands and runs only what is missing:

1. **Validates** the folder, `origin` (GitHub or Azure Repos) and what is already on `main`: nothing yet, a setup PR still open, older settings, setup in progress, or a project already adopted.
2. **Asks** the two questions for a new project: `Where will this project's user stories live?` (GitHub issues or Azure DevOps Boards) and `Where will the code live?` (GitHub or Azure Repos). When `origin` already names the code host, it asks you to confirm it instead.
3. **Runs the lane** as if you had typed it, with the lane's own checks and approval (see [Step 2](#6-step-2-set-up-one-lane)).
4. **Checks** sign-in to the code host and the tracker, and the settings on `main`.
5. **Shows** setup progress, or, once set up, the documents present and the open stories and PRs, from GitHub or Azure DevOps.
6. **Suggests** one next command, with up to two alternatives.

`init` writes nothing itself: every change is the lane's, in the lane's PR. Run it again any time.

**What it records.** The answers land in `.cuevik/config.json`, committed by the lane's PR. Setup A needs no extra keys. Setups B and C add a `tracker`:

```json
"tracker": {
  "kind": "azure-devops",
  "organization": "https://dev.azure.com/contoso",
  "project": "Fabrikam"
}
```

Setup B adds a `codeHost` too:

```json
"codeHost": {
  "kind": "azure-devops",
  "organization": "https://dev.azure.com/contoso",
  "project": "Fabrikam",
  "repository": "fabrikam-web"
}
```

**A customised Agile process.** If your organisation renamed a work item type, a state or a field, `adopt` asks and records it in the `tracker`. Anything left out uses the stock Agile name:

```json
"workItemTypes": { "epic": "Epic", "feature": "Feature", "story": "User Story", "bug": "Bug" },
"states": { "done": ["Closed", "Resolved"], "removed": ["Removed"] },
"fields": {
  "acceptanceCriteria": "Microsoft.VSTS.Common.AcceptanceCriteria",
  "storyPoints": "Microsoft.VSTS.Scheduling.StoryPoints"
}
```

### Get each developer ready: /cuevik-ship:init

Each developer runs it once on their machine, and again whenever they are unsure what to do next. It is read-only:

- **Validates** the settings on `main`. Not set up yet: it names `/cuevik-start:init`. Older settings: it names `/cuevik-start:migrate`.
- **Sets up this machine:** sign-in to the code host and, on Azure DevOps, to Azure Boards, and the folder where each story's worktree goes (saved in your git config if you say so).
- **Shows** your stories in flight and where each stands, PRs waiting for review, and the open stories.
- **Suggests** one command: merge a waiting PR, resume a story at its next step, check stories with `ready`, start the next story with `04-plan-intent`, or brainstorm a new idea (on an adopted project: file it as a story issue first).

---

## 6. Step 2: set up, one lane

Pick one lane. `init` picks it for you from what it finds; you can also run the lane's command directly.

### Fresh project, all on GitHub: the full setup

The full setup is ten steps, run in order, one session and one PR each. Each step reads the approved documents before it, so the order matters. You can start the next step while the previous step's PR is still open, one step ahead at most.

| Step | Hat | You get |
|---|---|---|
| `00-bootstrap` | Architect | The GitHub repo, an optional project board, `CONTRIBUTING.md` and the `.cuevik/` settings |
| `01-product-concept` | Product Owner | `docs/PRODUCT.md`: what it is, who it is for, why |
| `02-product-requirements` | Product Owner | `docs/PRD.md`: numbered, testable requirements |
| `03-architecture` | Architect | `docs/ARCHITECTURE.md` |
| `04-tech-stack` | Architect | `docs/TECH-STACK.md` and the build, test and lint commands |
| `05-test-strategy` | Architect | `docs/TEST-STRATEGY.md` |
| `06-ai-tool-guide` | Architect | `docs/AI-TOOL-GUIDE.md` and the files each AI assistant reads |
| `07-readme` | Architect | The real `README.md` |
| `08-backlog` | Product Owner | `docs/BACKLOG.md` and the epics and stories as GitHub issues |
| `09-finalize` | Architect | The permanent rules in `CONTRIBUTING.md`; setup is done |

Every command is `/cuevik-start:<step>`. Check progress any time with `/cuevik-start:status`, and tidy local branches at the end with `/cuevik-start:cleanup`. Details for each step are in the [cuevik-start reference](#10-reference-cuevik-start).

**Express, for an MVP or spike.** `/cuevik-start:express` does the work of `00`, `01`, `02` and `08` in one session and one PR: working rules, a lean concept and requirements, and the backlog. It skips architecture, tech stack, test strategy, AI guide and README. Run `03-architecture` and the steps after it later to graduate.

### Existing project with code: adopt

`/cuevik-start:adopt` takes an existing project on in one session and one PR, without changing how the team already works. It works in all three setups.

- **Records where things live.** It reads the code host from `origin`, asks where the stories live and, on Azure DevOps, any renamed types, states or fields.
- **Drafts three documents from what is there.** `PRODUCT.md` from the README, the docs and the open epics. `ARCHITECTURE.md` and `TECH-STACK.md` from the code, the manifests, the infrastructure files and the CI pipeline. Every statement cites its source, and what nobody knows becomes an open question, never a guess.
- **Adds the tooling layer.** The install, run, test, lint and build commands it finds, confirmed and run once each, are appended to `CONTRIBUTING.md`.
- **Leaves the rest alone.** No `PRD.md` (your stories are the requirements), no change to `README.md`, and no change to branch rules, workflows, settings, boards or work items.

Wear the Architect hat for the architecture and tech stack, and the Product Owner hat for the product concept. After the PR merges, revise any of the three with `/cuevik-docs:update`.

### Fresh project with stories in Azure Boards

**Code on GitHub (setup C):** run the full setup or `express` as above. `00-bootstrap` asks for the Azure DevOps organisation, project and any renamed process names, and records them. It files the initiation items in Azure Boards: an Epic and one Task per step, tagged `initiation`, so they never count as stories. There is no board to choose, because Azure Boards is the board. `08-backlog` files Epics and User Stories, each story a child of its epic, with its acceptance criterion in the criteria field. Each step PR ends with `Fixes AB#<n>`. That closes the item only when the repo is connected to Azure Boards.

**Code on Azure Repos (setup B):** the same, plus the repo. `00-bootstrap` asks for the repo's name, then creates it on Azure Repos or connects the one there, pushes the empty first commit and checks that `main` is the default branch. Creating a repo needs the *Create repository* permission. `git` needs its own sign-in: `az login` does not give one, so use Git Credential Manager (part of Git for Windows) or a personal access token. The merge-order check is a pipeline, `.azure-pipelines/cuevik-init-order.yml`, made required on `main` by the `init-order` build-validation policy. Adding the policy needs *Edit policies*, and the pipeline needs an agent: a new organisation must ask Microsoft for its free hosted parallel job. Without either, bootstrap leaves the check off, says `Governance: not enforced` in the PR with the commands an administrator runs later, and the local gate still stops a step from starting out of order. Each PR links its work items and deletes its branch when it completes.

### Older projects

If a command stops with `.cuevik/config.json is schemaVersion <n>`, the settings are from an older plugin version. Run `/cuevik-start:migrate` and merge its PR. `init` spots this and suggests it.

---

## 7. Step 3: ready (Product Owner, optional)

Before a developer picks a story up, put on the Product Owner hat and check it: can a developer build it, and can anyone tell when it is done, without asking the author?

```text
/cuevik-ship:ready #41 #42                      GitHub issues
/cuevik-ship:ready AB#123 AB#124                Azure Boards, by id
/cuevik-ship:ready --iteration "Fabrikam\Sprint 12"
/cuevik-ship:ready --area "Fabrikam\Web" --state New
```

Each story comes back **Ready**, **Needs work** or **Blocked**. It checks the description, the acceptance criteria, the size (Azure DevOps), the parent, the area and iteration and the state. It also flags criteria a tester cannot check, open questions such as `TBD`, a story too big for one piece of work (with a suggested split), dependencies named but not linked, and stories with no user or reason. It suggests rewrites of weak criteria, and asks for any number the story does not give instead of inventing one.

It is read-only. Fix the stories in GitHub or Azure Boards yourself, then run it again.

---

## 8. Step 4: ship

`cuevik-ship` takes one story from idea to a merged code PR. Each story gets its own worktree, so several can be in flight at once. Every command is `/cuevik-ship:<name>`, one session each.

### Story already exists: start at plan intent

This is the usual start in setups B and C, on any adopted project, and for any GitHub issue that is already a clear story or a bug.

| Step | What you do | What you get |
|---|---|---|
| `04-plan-intent AB#123` or `04-plan-intent #123` | Confirm the problem and the scope | `intent.md`: the problem before any solution |
| `05-design-spec` | Review the design | `spec.md`: behaviour, data, rules and tests, following your test strategy when there is one |
| `06-build-plan` | Review the plan | `plan.md`: an ordered task list a fresh session can build |
| `07-execute-plan` | Review and merge the code PR | The code, after a mandatory code review, in one PR to `main` that closes the story |

For an Azure Boards story, `04-plan-intent` reads its description and acceptance criteria as the first draft of the problem. A description typed straight into `04` is filed as a work item: a Bug for a bug, a User Story otherwise.

### No story yet: start at brainstorm (fresh project)

For a new idea, start earlier. On Azure Boards the idea is filed as a User Story tagged `idea`, and `03` links each story to its epic as its parent. These three steps work on `docs/PRD.md`, so on an adopted project they stop and tell you to file the idea as a story issue, then run `04-plan-intent #<n>`.

| Step | What you do | What you get |
|---|---|---|
| `01-brainstorm "<idea>"` | Explore the idea, then approve or reject it | The idea filed as a story (a GitHub issue labelled `idea`, or an Azure Boards User Story tagged `idea`), checked for duplicates first, and the brainstorm notes |
| `02-audit-prd` | Review the requirement changes | The idea checked against `PRODUCT.md` and `PRD.md`, and ratified as new or changed requirements |
| `03-create-backlog` | Approve the list | The idea becomes a story (or several) under the right epic |

Then carry on at `04-plan-intent #123` (or `AB#123`), as above.

### Where the work goes

- **The story's own working files** (`intent.md`, `spec.md`, `plan.md`, the brainstorm notes) live under `docs/ship/<n>-<slug>/` on the story's own branch. They never reach `main`, so `main` holds only code and the project's documents.
- **Steps 01, 04, 05 and 06** open their PRs into the story's branch. **Steps 02 and 07** open their PRs to `main`.
- **Each step starts only when the previous step's PR is merged.** If you are unsure which step is next, run `/cuevik-ship:init`.

### Finish

Merge the code PR from `07-execute-plan`. On GitHub issues, `Closes #123` closes the story. On Azure Boards, see [supported setups](#3-supported-setups) for how the story moves. Then run `/cuevik-ship:cleanup <n>` from the main checkout. It removes the worktree and local branches, and keeps the story's working files reachable as an archive tag.

### A day in setup C

1. The Product Owner writes stories in Azure Boards and runs `/cuevik-ship:ready --iteration "Fabrikam\Sprint 12"`, then fixes what it flags.
2. A developer runs `/cuevik-ship:init`. It suggests `/cuevik-ship:04-plan-intent AB#123`.
3. The developer runs `04`, `05`, `06` and `07`, one session each, merging each PR before the next step.
4. The code PR on GitHub ends with `Fixes AB#123`. Merging it closes the story, through the Azure Boards app for GitHub.
5. The developer runs `/cuevik-ship:cleanup 123` and asks `/cuevik-ship:init` what is next.

---

## 9. Keep the documents true, and kickoff decks

**cuevik-docs** installs with the other two. When reality drifts from a document, run `/cuevik-docs:audit` to find gaps, contradictions and repeats, and `/cuevik-docs:update <document>` to change one document through a reviewed PR. `update` also lists every document built from the one you changed, so you can review them. Never re-run a finished setup step to change its document.

**cuevik-deck** is standalone. `/cuevik-deck:kickoff-meeting` turns a Statement of Work into a reviewed brief and a kickoff deck. It needs no repository.

Both are described in full in the reference below.

---

## 10. Reference: cuevik-start

Every command is `/cuevik-start:<name>`. The numbered steps run on branch `init/<name>`: `/cuevik-start:03-architecture` works on `init/architecture`. The number only shows the order; everything a repo keeps about a step uses the name alone. The line under each heading is generated from the plugin's own step registry and lineage.

Two small files describe the project to the plugins, and the setup lane writes both. `.cuevik/config.json` records where stories and code live and, on GitHub, whether there is a project board. `.cuevik/lineage.json` holds who owns and reviews each document and what it is built from. The plugins never copy their own files into your repo.

### init

<!-- gen:cmd-cuevik-start-init -->

**Branch:** The lane's  ·  **PR to:** `main`  ·  **Writes:** Nothing itself; the lane it runs writes its own files  ·  **You:** Answer its questions, then the lane's

<!-- /gen:cmd-cuevik-start-init -->

Start here, in the project folder, whether the project is new or already has code. `/cuevik-start:init` works out where the project stands and runs only what is missing:

- **Validate.** It reads the folder, `origin` (GitHub or Azure Repos) and `main`: no settings yet, a setup PR still open, settings from an older version, initiation in progress, or an adopted repo.
- **Set up.** A new project is asked where its stories will live (GitHub issues or Azure DevOps Boards) and where its code will live (GitHub or Azure Repos), then full (`00-bootstrap`) or lean (`express`). A repo with code runs `adopt`; older settings run `migrate`. The lane runs as if you had typed it, with its own plan and approval. This holds in all three setups.
- **Check, show, suggest.** It checks sign-in and the settings on `main`, shows initiation progress (or, once set up, the documents present and the open stories and PRs), and ends with one recommended command and up to two alternatives.

`init` writes nothing itself: every change is the lane's, in the lane's PR. Run it again any time.

### 00-bootstrap

<!-- gen:step-00-bootstrap -->

**Owner:** Architect  ·  **Reviewers:** Architect  ·  **Reads:** —  ·  **Writes:** `CONTRIBUTING.md`, `.cuevik/config.json`, `.cuevik/lineage.json`, `.markdownlint.json`, `.github/workflows/cuevik-init-order.yml`, `.azure-pipelines/cuevik-init-order.yml`  ·  **Then:** `/cuevik-start:01-product-concept`

<!-- /gen:step-00-bootstrap -->

Connects or creates the GitHub repo and, if you want one, a project board, then lands the governance baseline. Run it first, in the project folder. It is the only step that creates things outside your repo, so it shows its checks, lists every change with its commands, and asks once to make them all.

- **Repo.** Connects the folder to a GitHub repo, or creates one. It asks for the owner and name, and for the visibility of a new repo (private is suggested). In an empty folder it clones an existing repo. It stops if the folder has files but no repo (it never commits your files for you), if the folder sits inside another repo, or if `origin` is not on GitHub.
- **Board (optional).** Asks who owns the project board (the repo's owner by default), lists that owner's open boards, and lets you pick one, create a new one, or use no board. A new board starts from one of three choices: the Cuevik template (recommended), your own template (pick one of your boards or paste its link), or a blank board. If the template cannot be read, it asks again. A blank board gets only GitHub's default Status options (`Todo`, `In Progress`, `Done`). The board needs a single-select field named `Status`; without one it is not used. If bootstrap cannot reach Projects (no `project` scope, or a cloud session) it goes on without a board. A board problem never stops bootstrap: the result is recorded in `.cuevik/config.json` as `configured`, `partial` (with what is missing) or `none`, and reported in the PR.
- **Remote changes.** Approved together with one yes: create the board and link it to the repo (when you chose a board), turn on auto-delete for merged PR branches, so GitHub removes each PR's branch when it merges, and file the initiation issues. Then, when there is a board, it checks its seven workflows are on and walks you through turning on any that are off (GitHub offers no way to do this for you), including `Auto-add to project` with this repo in its filter. You may skip them; the board is then recorded as `partial`.
- **Initiation issues.** An `Epic: Project Initiation` epic and one story per later step, such as `INIT-01: Product Concept`, labelled `initiation`, assigned to you, linked as sub-issues of the epic. With a board they are also added to it, with Item Type (Epic or Story), Priority, Size and Efforts (hours) set when the board has those fields; on a board with no sprints yet, `Sprint-00` is created and they all go in it. Each step's PR closes its story when it merges, and the last step closes the epic, so the board shows how far setup has got. They never carry the `epic` or `story` labels, so the real backlog never picks them up.
- **The PR.** Opens `init/bootstrap` with `CONTRIBUTING.md`, `.cuevik/config.json`, `.cuevik/lineage.json` and `.markdownlint.json`. An existing `.markdownlint.json` is kept. An existing `CONTRIBUTING.md` keeps its text: the governance text is inserted after its first heading and you see the diff first. If the repo has no commit yet, it first makes one empty commit, `chore: initialize repository`, on `main` and pushes it. That is the only commit bootstrap makes on `main`.
- **The governance text** covers the review flow, Conventional Commits and the rule never to push to `main`. It also carries the initiation-only branching table and the self-review checklist, which `09-finalize` removes.
- **It stops, and says what to fix,** if `gh` is not signed in, the default branch is not `main`, you lack admin rights on the repo, the repo is already bootstrapped, or a `00-bootstrap` PR is already open.

Review the PR:

- `CONTRIBUTING.md` holds the governance text verbatim, with both `INITIATION-ONLY` markers. If it already existed, your text is unchanged.
- No stack-specific commands in `CONTRIBUTING.md`.
- `.cuevik/config.json` says whether the repo has a board (`boardState`), names it with ids read from GitHub when it does, and holds the initiation issue numbers.
- `.cuevik/lineage.json` matches the plugin's default lineage.
- Auto-delete is on: `gh repo view --json deleteBranchOnMerge` returns `true`.
- No plugin files (runner, registry, templates, roles) in the diff.

Not yet tested: linking a user-owned board to an organisation-owned repo.

### 01-product-concept

<!-- gen:step-01-product-concept -->

**Owner:** Product Owner  ·  **Reviewers:** Product Owner  ·  **Reads:** —  ·  **Writes:** `docs/PRODUCT.md`  ·  **Then:** `/cuevik-start:02-product-requirements`

<!-- /gen:step-01-product-concept -->

Defines what the product is, who it is for and why it exists. Claude interviews you as the Product Owner with the `superpowers` brainstorming skill: one open question at a time, anchored in real moments, with a short playback of what it heard after each part for you to correct. It pushes back: every feature must answer *what user problem does this solve?*, and nothing technical belongs here. The result is `docs/PRODUCT.md` with seven sections: Overview, Target Users (including Stakeholders), Features, Scope (In / Out), Success Criteria, Key Assumptions & Validation, Anti-Patterns. You can paste a one-paragraph pitch first: Claude drafts a strawman where every statement traces to your pitch, then interviews you over it.

### 02-product-requirements

<!-- gen:step-02-product-requirements -->

**Owner:** Product Owner  ·  **Reviewers:** Product Owner  ·  **Reads:** `docs/PRODUCT.md`  ·  **Writes:** `docs/PRD.md`  ·  **Then:** `/cuevik-start:03-architecture`

<!-- /gen:step-02-product-requirements -->

Turns the concept into numbered, testable requirements. Claude brainstorms each section with you as the Product Owner, one at a time: it drafts Overview to Features from `docs/PRODUCT.md`, then asks what is missing; for each capability it asks first, may offer labelled possible behaviours to pick from, attacks the drafted requirements (failures, limits, invalid input), and only then asks you to approve. Every number comes from you. The result is `docs/PRD.md` with twelve sections: Overview, Target Users, Problem Statements, Features / Capabilities, User Stories, Functional Requirements, Non-Functional Requirements, Acceptance Criteria, Out of Scope (This Release), Dependencies & Assumptions, Constraints (Non-Architectural), Risks & Edge Cases.

The Product Owner blocks the PR if:

- acceptance criteria are vague ("works correctly", "performs well")
- a feature has no user story
- a requirement does not trace back to `docs/PRODUCT.md`
- implementation, architecture or stack details appear
- out-of-scope items are implied instead of listed
- requirements lack unique IDs

### 03-architecture

<!-- gen:step-03-architecture -->

**Owner:** Architect  ·  **Reviewers:** Architect, Product Owner  ·  **Reads:** `docs/PRD.md`  ·  **Writes:** `docs/ARCHITECTURE.md`  ·  **Then:** `/cuevik-start:04-tech-stack`

<!-- /gen:step-03-architecture -->

Designs the system from the requirements. Claude works through it with you as the Architect, one section at a time: it asks first, may offer two or three labelled possible designs with their trade-offs to pick from, attacks each draft (a failing component, load at the PRD's targets, a breach), and only then asks you to approve. Every number comes from the PRD or from you, and product names go to the next step. The result is `docs/ARCHITECTURE.md` with eight sections: System Architecture, Data Design, Data Flow & Interactions, Key Design Decisions, Implementation Conventions, Integration Points, Security Posture & Data Classification, Non-Functional Approach.

Every significant decision is written as **Context, Decision, Alternatives rejected, Trade-offs**. The Product Owner co-reviews the scope only. If the architecture contradicts or widens the scope in the PRD, they block the PR with a written scope conflict. Resolving it takes a PRD update through its own PR first, then the architecture is revised.

### 04-tech-stack

<!-- gen:step-04-tech-stack -->

**Owner:** Architect  ·  **Reviewers:** Architect  ·  **Reads:** `docs/PRD.md`, `docs/ARCHITECTURE.md`  ·  **Writes:** `docs/TECH-STACK.md`, `CONTRIBUTING.md`  ·  **Then:** `/cuevik-start:05-test-strategy`

<!-- /gen:step-04-tech-stack -->

Locks the approved technologies and the trade-offs behind them. Claude starts from the products named during the architecture step, offers labelled candidates with their trade-offs for each open choice, and takes every version from you or from the technology's own release page, never from memory. The result is `docs/TECH-STACK.md` with six sections: Languages & Frameworks, Datastores, Cloud & Infrastructure Services, Key Libraries / Tools, Selection Trade-offs, Versions & Constraints.

It then appends a tooling layer (versions; install, run, test, lint and build commands; hooks) to the end of `CONTRIBUTING.md` between `TOOLING-LAYER` markers, writing `Not set yet` for any command not known before the code exists, using only technologies approved in `TECH-STACK.md` and leaving the governance layer from `00-bootstrap` untouched. The Architect blocks the PR if a technology choice has no justification against the alternatives.

### 05-test-strategy

<!-- gen:step-05-test-strategy -->

**Owner:** Architect  ·  **Reviewers:** Architect, Product Owner  ·  **Reads:** `docs/PRD.md`, `docs/ARCHITECTURE.md`, `docs/TECH-STACK.md`  ·  **Writes:** `docs/TEST-STRATEGY.md`  ·  **Then:** `/cuevik-start:06-ai-tool-guide`

<!-- /gen:step-05-test-strategy -->

Sets how the product will be verified. Claude reads the PRD, the architecture and the tech stack, summarizes what needs verifying, and interviews the Architect one section at a time. The result is `docs/TEST-STRATEGY.md` with six sections: Test Levels, Coverage Target, Test Environment & Data, NFR Verification, Quality Ownership, Defect Management.

Every number, the coverage target above all, comes from you: with no coverage target the step cannot finish. NFR pass thresholds are copied from the PRD, never invented, and no test tool is named that `TECH-STACK.md` does not list. The Architect owns it and the Product Owner co-reviews, checking that every Must requirement maps to a test level. The AI tool guide, the README and the backlog are built after it and can refer to it.

### 06-ai-tool-guide

<!-- gen:step-06-ai-tool-guide -->

**Owner:** Architect  ·  **Reviewers:** Architect  ·  **Reads:** `docs/ARCHITECTURE.md`, `docs/TECH-STACK.md`, `docs/TEST-STRATEGY.md`  ·  **Writes:** `docs/AI-TOOL-GUIDE.md`, `CLAUDE.md`, `.github/copilot-instructions.md`, `.claude/settings.json`  ·  **Then:** `/cuevik-start:07-readme`

<!-- /gen:step-06-ai-tool-guide -->

Sets the rules AI coding assistants follow on this project. It asks which AI tools the team uses, then writes `docs/AI-TOOL-GUIDE.md` and only the adapter files for those tools (`CLAUDE.md`, `.github/copilot-instructions.md`). The shared rules live in the guide; each adapter points to it and holds only tool-specific settings. If the team uses Claude Code, it also writes `.claude/settings.json` with the plugins you pick for the team (for example `superpowers` and `code-review`), so everyone who opens the repo is offered the same ones. Tools that are not plugins, such as graphify, are listed in the guide as a manual prerequisite.

The guide has ten sections: Project Context, Coding Conventions, Scope Boundaries, Banned Patterns, Testing Rules, Documentation Rules, Decision Escalation, Agent Behavior Rules, Off-Limits Boundaries, Workflow Conventions. The Testing Rules are consistent with the levels and coverage target in `TEST-STRATEGY.md`.

### 07-readme

<!-- gen:step-07-readme -->

**Owner:** Architect  ·  **Reviewers:** Architect  ·  **Reads:** `docs/PRODUCT.md`, `docs/PRD.md`, `docs/ARCHITECTURE.md`, `docs/TECH-STACK.md`, `docs/TEST-STRATEGY.md`, `docs/AI-TOOL-GUIDE.md`  ·  **Writes:** `README.md`  ·  **Then:** `/cuevik-start:08-backlog`

<!-- /gen:step-07-readme -->

Replaces the repo's boilerplate README with the project's real entry point, built from the documents before it: Project Overview, Key Concepts, Prerequisites, Environment Setup, Install & Run, Run Tests, Project Structure, Further Reading. Leftover placeholder text is removed. If application code already exists, every command in the README is run before it is committed; if not (docs-first), Environment Setup is written as the intended setup and marked pending and unverified until the app is scaffolded, while prerequisites, install and test show pointers to `TECH-STACK.md` and `CONTRIBUTING.md` instead of copied versions or commands. You confirm which mode applies.

### 08-backlog

<!-- gen:step-08-backlog -->

**Owner:** Product Owner  ·  **Reviewers:** Product Owner  ·  **Reads:** `docs/PRODUCT.md`, `docs/PRD.md`, `docs/ARCHITECTURE.md`, `docs/TECH-STACK.md`, `docs/TEST-STRATEGY.md`, `docs/AI-TOOL-GUIDE.md`, `README.md`  ·  **Writes:** `docs/BACKLOG.md`  ·  **Then:** `/cuevik-start:09-finalize`

<!-- /gen:step-08-backlog -->

Derives epics and stories from the PRD (one epic per capability section, one story per requirement, titled `PRD-NNN: <Title> (<Priority>)`), asks you for the priority of each non-functional requirement, shows them, and writes nothing until you approve. It then creates the GitHub issues one at a time, labelled `epic`, `story` and `priority:*`, links each story to its epic as a sub-issue, adds them to the board when the repo has one, and records the initial backlog in `docs/BACKLOG.md`: Summary, Epics, Stories, Out-of-Scope Notes.

After setup, GitHub is the backlog. `docs/BACKLOG.md` is a frozen point-in-time snapshot and the issues are authoritative. Issues are always filed. If the repo has no board you can pause to set one up (a PR on `.cuevik/config.json`) and re-run, which reuses the issues already filed, or continue without one.

### 09-finalize

<!-- gen:step-09-finalize -->

**Owner:** Architect  ·  **Reviewers:** Architect  ·  **Reads:** `docs/TECH-STACK.md`  ·  **Writes:** `CONTRIBUTING.md`  ·  **Then:** `/cuevik-start:cleanup`

<!-- /gen:step-09-finalize -->

Ends initiation. It reads `CONTRIBUTING.md` from `main`, removes the fenced `INITIATION-ONLY` block (the branching table and the self-review checklist), keeps the permanent governance and the tooling layer exactly as they are, and puts a short development-phase stub where the block was. It does not write a full development policy: the team expands the stub later with `/cuevik-docs:update`. If the markers are missing it stops rather than guess which lines to delete. Its PR also closes the initiation epic.

Before the PR opens it runs `cuevik-docs:audit` read-only over the document set and puts the findings in the PR body. This is advice, never a gate; fix findings afterwards with `/cuevik-docs:update`.

Initiation is complete when this PR is merged.

### status

<!-- gen:cmd-cuevik-start-status -->

**Branch:** none  ·  **PR to:** none  ·  **Writes:** Nothing (report only)  ·  **You:** Read the report

<!-- /gen:cmd-cuevik-start-status -->

Read-only. It shows how far setup has got from what is merged on GitHub, and writes nothing. The rows come from a script that ships with the plugin, so the same repo always gives the same report. Every step also runs it at the start of its session, and takes from the same run whether it may start. When a step starts, its story on the board (if the repo has one) moves to Working with today's start date, and the previous story gets the date its PR merged as its end date.

It starts with a progress line, one cell per step, such as `██░░░░░░░░ 2/10 · next: 02-product-requirements`, then a row per step. The merged PR decides each row. If an initiation issue disagrees, for example a story closed with no merged PR, it adds a line saying so but does not change the row. For a repo with no board, or an incomplete one, it adds a `Board:` line saying so and how to add or repair it. If `.cuevik/config.json` is older than the current contract, it adds a line telling you to run `/cuevik-start:migrate`. For a repo set up with `express`, the four steps it covered show as merged by the Express PR.

### cleanup

<!-- gen:cmd-cuevik-start-cleanup -->

**Branch:** none  ·  **PR to:** none  ·  **Writes:** Deletes merged local `init/*` branches; after `09`, can relax the `main` ruleset  ·  **You:** Confirm the list; keep or relax the ruleset

<!-- /gen:cmd-cuevik-start-cleanup -->

Deletes the local `init/*` branches whose PR is merged. It skips and reports any that are not merged, or that have local commits the PR never got, and lists what it will delete and asks first. Once `09-finalize` is merged it also records the End date of the last story and of the initiation epic on the board, if the repo has one. Run it any time, typically after `09-finalize` merges. GitHub has already deleted the remote branches.

Once `09-finalize` is merged it also offers to relax the `main` ruleset that `00-bootstrap` set up. The ruleset's `init-order` check has nothing left to gate, but its up-to-date rule still makes every PR catch up with `main` before it merges, which costs a CI re-run each time another PR merges first. `Keep` (recommended) changes nothing; `Relax` drops the check and the up-to-date rule, and keeps the PR requirement and the bans on direct push, deletion and force-push.

### express

<!-- gen:cmd-cuevik-start-express -->

**Branch:** `init/express`  ·  **PR to:** `main`  ·  **Writes:** Governance files, `PRODUCT.md`, `PRD.md`, `BACKLOG.md`, issues  ·  **You:** Interviews, approve, review and merge

<!-- /gen:cmd-cuevik-start-express -->

The lean path for an MVP or spike. Run it instead of the full setup, in the project folder of a repo that is not bootstrapped yet. In one session and one PR, from branch `init/express`, it does the work of `00`, `01`, `02` and `08`:

- **A pitch, if you have one.** It asks first for an optional one-paragraph pitch. With one, `01` drafts a strawman in which every statement traces to the pitch; without, it interviews you as usual.
- **Bootstrap without a board.** The repo, `CONTRIBUTING.md` (the permanent rules plus a short initiation block that holds only the self-review checklist), `.cuevik/config.json` (`boardState` `none`, `backlogModel` `flat`), the default `.cuevik/lineage.json`, `.markdownlint.json`, and the initiation issues: one story per step `01` to `09`, each a `Task` where the org has issue types, and **no epic**.
- **A lean `PRODUCT.md` and `PRD.md`.** `PRODUCT.md` fills Overview, Target Users, Features, Scope and Success Criteria. `PRD.md` fills Overview, Features / Capabilities, Functional Requirements, Acceptance Criteria and Out of Scope. Every other heading stays, with one line saying it is not covered in the Express lane. The writing rules are the same as in the full steps.
- **The backlog.** `08` files the stories as `Feature`s (where the org has issue types) and writes `docs/BACKLOG.md`, with no epics filed as issues — they stay as logical rows in `BACKLOG.md` — and no question about a board.
- **What it skips.** `03` to `07` and `09`: no `ARCHITECTURE.md`, `TECH-STACK.md`, `TEST-STRATEGY.md`, `AI-TOOL-GUIDE.md` or `README.md`.

The PR has four commits (bootstrap, `PRODUCT.md`, `PRD.md`, `BACKLOG.md`) and both roles review it: the Architect for the governance files, the Product Owner for the three documents. It closes the stories for `01`, `02` and `08`; the other stories stay open (there is no epic).

To graduate later, run `/cuevik-start:03-architecture` and the steps after it as usual. The merged Express PR counts as the PR of the steps it covered, and `/cuevik-docs:update` deepens the lean documents.

### adopt

<!-- gen:cmd-cuevik-start-adopt -->

**Branch:** `init/adopt`  ·  **PR to:** `main`  ·  **Writes:** `.cuevik/`, `PRODUCT.md`, `ARCHITECTURE.md`, `TECH-STACK.md`, tooling layer in `CONTRIBUTING.md`  ·  **You:** Interviews, approve, review and merge

<!-- /gen:cmd-cuevik-start-adopt -->

For a repo that already has code. Run it instead of the full setup, in the project folder. In one session and one PR, from branch `init/adopt`, it takes the repo under the plugins without changing how the team already works:

- **Where things live.** It reads the code host from `origin` (GitHub or Azure Repos) and asks where the user stories live (GitHub issues, or Azure DevOps Boards, with any renamed types, states or fields of a customised process). It records both in `.cuevik/config.json`, with `origin` `adopted`, and writes a lineage of the four documents it adopts. Organisation and project names go only there.
- **`PRODUCT.md` from what exists.** It drafts a strawman from the README, the docs and the open epics, with a source beside every statement, then interviews you only where there are gaps. The code alone is never a source for who the product is for or why.
- **`ARCHITECTURE.md` and `TECH-STACK.md` as built.** Drafted from the code, the manifests and lock files, the infrastructure files and the CI pipeline, each statement citing its file. You confirm each part and give the reasons behind the decisions; what nobody knows is listed as an open question, never guessed. Versions come from the repo's own files.
- **The tooling layer.** The install, run, test, lint and build commands found in the repo, confirmed and run once each, appended to `CONTRIBUTING.md` (created if missing). Nothing else in it changes.
- **What it leaves alone.** No `PRD.md` (the stories are the requirements), no change to `README.md` or any other file, no branch ruleset, workflow, setting, board or work item. It reads the branch policy on `main` and reports it in the PR.

The PR has four commits (settings, `PRODUCT.md`, `ARCHITECTURE.md`, `TECH-STACK.md`) and opens on GitHub or Azure Repos. After it merges, revise the documents with `/cuevik-docs:update`; the numbered steps and `status` say they do not apply to an adopted repo.

### migrate

<!-- gen:cmd-cuevik-start-migrate -->

**Branch:** `init/migrate`  ·  **PR to:** `main`  ·  **Writes:** The two `.cuevik/` files, and the merge-order workflow if the repo has one  ·  **You:** Approve, review and merge

<!-- /gen:cmd-cuevik-start-migrate -->

Brings an older repo up to date. Run it when a step, `cuevik-ship` or `cuevik-docs` stops with `.cuevik/config.json is schemaVersion <n>` (or the same for `.cuevik/lineage.json`). It reads `.cuevik/config.json` and `.cuevik/lineage.json` from `main` and, after showing the exact edits and getting your yes, opens one PR from `init/migrate` that sets the config to version 7 and the lineage to version 2: it renames the stories' keys and the lineage's steps from numbered ids to step names (`04-tech-stack` becomes `tech-stack`), and adds whatever an older file lacks (`origin`, `boardState`, `backlogModel`, the `docs/TEST-STRATEGY.md` entry with its upstream links). If the repo has the merge-order workflow, it replaces it with the current one.

Nothing else changes: no issue is filed, `CONTRIBUTING.md` is not touched (its initiation-only table keeps the old branch names until `09-finalize`), and it never merges. PRs already merged or open on the old numbered branches still count; the steps still to run use `init/<name>`. A repo that is already current gets `Nothing to migrate.` Merge the PR, then re-run the step you wanted. A repo migrated from before the test strategy step has no initiation story for `05-test-strategy`, so `status` lists that step as not started until you run it.

To revise a document after its step is merged, use `/cuevik-docs:update <document>` instead of re-running the step.

---

## 11. Reference: cuevik-ship

Takes one story from idea to a merged code PR. Run it in a project set up by `init` (any lane), because it reads `.cuevik/config.json`. `<n>` is the story's number (the GitHub issue or the Azure Boards work item) and `<slug>` its short name. The line under each heading is generated from the branches-and-files table in section 14.

### How a story moves

- **One issue at a time.** Each issue gets its own git worktree, so several issues can be in flight at once. Where worktrees live is a setting on your machine, not committed to the project.
- **One rule.** Files under `docs/ship/<n>-<slug>/` go to the issue's own branch, `ship/<n>-<slug>/issue`. Everything else goes to `main`. `docs/ship/` never reaches `main`.
- **The issue branch** holds only that folder and is never merged. `01-brainstorm` creates it, or `04-plan-intent` does for an issue that has none, such as a bug fix or a split story.
- **Where each step goes.** Steps 01, 04, 05 and 06 work on a branch under `ship/<n>-<slug>/` and their PRs go back into the issue branch. Steps 02 and 07 are cut from `main` and their PRs go to `main`. Step 03 writes only to the tracker: no branch, no PR.
- **Merged means final.** Each step checks that the previous step's PR is merged before it does anything. Unlike `cuevik-start`, an open PR does not count.
- **References.** The issue description carries a `## References` section between `<!-- cuevik-ship:references -->` markers: links to the issue's files, never file content. Every command refreshes it, so do not edit between the markers.
- **Labels only.** `idea`, `epic`, `story` and `priority:*`. GitHub issue types are not used, because user-owned repos do not have them.
- **Azure Boards stories.** With stories in Azure Boards, every step runs as on GitHub. An idea is a User Story tagged `idea`, a story's epic is its parent link, and labels go on as tags and comments as discussion comments; the References block is shown in each step's report instead. PR text uses `AB#<n>` where GitHub uses `#<n>`.
- **Adopted projects.** On a project set up by `adopt` there is no `docs/PRD.md`: the stories are the requirements. `01`, `02` and `03` stop, and work starts at `04-plan-intent #<n>` (or `AB#<n>`). `04` writes a problem statement, since there is no `PRD-NNN` to slice. `04` and `05` say once which documents the project lacks (`PRD.md`, and `AI-TOOL-GUIDE.md` or `TEST-STRATEGY.md` unless the team added them) and carry on without them.

### init

<!-- gen:cmd-cuevik-ship-init -->

**Branch:** none  ·  **PR to:** none  ·  **Writes:** Nothing (report only; the worktree root in your git config on your yes)  ·  **You:** Run the command it suggests

<!-- /gen:cmd-cuevik-ship-init -->

The developer's first command on a project that is already set up, and the one to run whenever you are unsure what to do next. `/cuevik-ship:init`:

- **Validates** the folder and the `.cuevik/` settings on `main`. Not set up: it names `/cuevik-start:init` (or the open setup PR). Older settings: it names `/cuevik-start:migrate`.
- **Sets up this machine:** sign-in to the code host and, on Azure DevOps, to Azure Boards, and the worktree root (saved in your git config if you say so).
- **Checks** the tracker and code host pair, a tracker read, the worktree root and `cuevik-docs`.
- **Shows** your issues in flight (where each stands and any PR waiting), the open PRs and the open stories, from GitHub or Azure DevOps.
- **Suggests** one command: merge the waiting PR, resume an issue at its next step, check stories with `ready`, start the next story with `04-plan-intent`, or brainstorm a new idea (on an adopted project: file it as a story issue first).

It creates no branch, worktree, issue or PR, and changes nothing in the tracker.

### 01-brainstorm

<!-- gen:cmd-cuevik-ship-01-brainstorm -->

**Branch:** `ship/<n>-<slug>/01-brainstorm`  ·  **PR to:** `ship/<n>-<slug>/issue`  ·  **Writes:** Idea story (GitHub issue or Azure Boards work item) and brainstorming folder  ·  **You:** Approve or reject, then merge

<!-- /gen:cmd-cuevik-ship-01-brainstorm -->

Takes an idea or an existing issue number. Not on an adopted project: there it stops and points to `04-plan-intent`.

- **Duplicates first.** Before it asks anything, it checks existing `idea` issues in any state, and stories, so a duplicate never gets a number.
- **Issue at the start.** For a new idea it asks for 2–3 sentences, files a GitHub issue labelled `idea` straight away, then creates the issue branch, the worktree and the brainstorming folder, so findings are saved from the first minute.
- **The folder.** `docs/ship/<n>-<slug>/brainstorming/` holds `brainstorm.md`, plus attachments and any other files found along the way.
- **An existing issue.** It refuses an epic, sends a bug to `04-plan-intent`, and accepts an existing story (step 03 then treats it as changed). It never closes a story that already existed.
- **The outcome** is the PR into the issue branch. If you reject the idea, that PR is the record, and the issue is closed as *not planned* once you say yes. An abandoned idea is closed the same way and cleaned up like a rejection.
- **The board.** If the repo has a board, an idea may land on it, and its card carries through when the idea becomes a story.

### 02-audit-prd

<!-- gen:cmd-cuevik-ship-02-audit-prd -->

**Branch:** `ship/<n>-<slug>/02-audit-prd` (cut from `main`)  ·  **PR to:** `main`  ·  **Writes:** `PRODUCT.md` and `PRD.md` changes  ·  **You:** Review and merge

<!-- /gen:cmd-cuevik-ship-02-audit-prd -->

Checks the approved idea against `docs/PRODUCT.md` and `docs/PRD.md`, and ratifies it into new or changed requirements. It uses `/cuevik-docs:audit` for the check.

- **Cut from `main`,** not from the issue branch, and its PR goes to `main`. `PRODUCT.md` and `PRD.md` are shared by every issue, and requirement numbers (`PRD-NNN`) must be allocated in one place. Cutting from `main` also means no `docs/ship/` file can leak into the PR.
- **`Refs #n`, never `Closes`.** Merging this PR must not close the issue; steps 04–07 still need it.
- **The ratification record** is a machine-readable block in this PR's body, plus a `Docs PR:` line in the issue's References. The brainstorm file keeps only step 01's decision.
- **Rejection here** is a comment on the issue and closing it, with no PR.

### 03-create-backlog

<!-- gen:cmd-cuevik-ship-03-create-backlog -->

**Branch:** none  ·  **PR to:** none  ·  **Writes:** GitHub issues: epic and stories  ·  **You:** Approve the list

<!-- /gen:cmd-cuevik-ship-03-create-backlog -->

Turns the ratified requirements into stories: GitHub issues, or Azure Boards work items. It writes only to the tracker; it does not write `docs/BACKLOG.md`, which is what `/cuevik-start:08-backlog` does once at setup.

- **The idea becomes a story.** Its title becomes `PRD-NNN: <Title> (<Priority>)` and the `idea` label is removed. Epics and stories share the labels `epic`, `story` and `priority:*` with `cuevik-start`.
- **Finding the epic.** In order: the parent of existing stories in the same PRD section, then an `epic` issue citing that section, then `docs/BACKLOG.md`, then a new epic. If several candidates fit it asks, and it never moves a story to another parent without your yes.
- **Splitting.** An idea that covers several requirements becomes several stories. The original issue keeps the first ID in prerequisite order, and you can change that in the approval table. Each extra story goes under its own PRD section's epic and starts its own branch set at `04-plan-intent`, linking back to the original's brainstorming.
- **The board.** If the repo has a board, issues are added to it only from a local session.
- **The gate for step 04.** Step 04 checks that the References have an `Epic:` line and that the issue no longer has the `idea` label.

### 04-plan-intent

<!-- gen:cmd-cuevik-ship-04-plan-intent -->

**Branch:** `ship/<n>-<slug>/04-plan-intent`  ·  **PR to:** `ship/<n>-<slug>/issue`  ·  **Writes:** `intent.md` in the work folder  ·  **You:** Review and merge

<!-- /gen:cmd-cuevik-ship-04-plan-intent -->

States the problem and scope before any solution is proposed, in `intent.md` in the issue's work folder. It creates the issue branch and worktree when the issue has none: a bug fix or refactor starts here, and so does each extra story from a split.

### 05-design-spec

<!-- gen:cmd-cuevik-ship-05-design-spec -->

**Branch:** `ship/<n>-<slug>/05-design-spec`  ·  **PR to:** `ship/<n>-<slug>/issue`  ·  **Writes:** `spec.md` in the work folder  ·  **You:** Review and merge

<!-- /gen:cmd-cuevik-ship-05-design-spec -->

Writes `spec.md` in the work folder: behaviour, data, rules and tests. When the project has a `docs/TEST-STRATEGY.md`, the tests follow its levels, its NFR verification methods and its coverage target; without one the step says so and carries on. If a later step changes an earlier file, the issue's References are refreshed.

### 06-build-plan

<!-- gen:cmd-cuevik-ship-06-build-plan -->

**Branch:** `ship/<n>-<slug>/06-build-plan`  ·  **PR to:** `ship/<n>-<slug>/issue`  ·  **Writes:** `plan.md` in the work folder  ·  **You:** Review and merge

<!-- /gen:cmd-cuevik-ship-06-build-plan -->

Turns the spec into `plan.md`: a dependency-ordered task list that a fresh session can execute.

### 07-execute-plan

<!-- gen:cmd-cuevik-ship-07-execute-plan -->

**Branch:** `ship/<n>-<slug>/07-execute-plan` (cut from `main`)  ·  **PR to:** `main`  ·  **Writes:** The code  ·  **You:** Review and merge the code PR

<!-- /gen:cmd-cuevik-ship-07-execute-plan -->

Builds the plan on a code branch cut from `main`, reading `plan.md` from the issue branch. Before it pushes, it runs a mandatory code review with Claude Code's built-in `code-review` skill: the PR goes up only when the review is clean or every finding is recorded as a deviation. It checks for that skill before building anything, and stops if Claude Code does not have it. It then opens the code PR to `main`, on GitHub or Azure Repos. That PR carries only the code, so no `docs/ship/` file reaches `main`. Its last line closes the story: `Closes #n` on GitHub issues, `Fixes AB#n` on Azure Boards. On Azure Repos the PR is also linked to the work item, which moves when the PR completes with *Complete associated work items* ticked. The final References refresh happens here.

### cleanup

<!-- gen:cmd-cuevik-ship-cleanup -->

**Branch:** none  ·  **PR to:** none  ·  **Writes:** Worktree, local branches, archive tag  ·  **You:** Confirm the list

<!-- /gen:cmd-cuevik-ship-cleanup -->

`/cuevik-ship:cleanup <issue#>` removes everything local for an issue and keeps what the links need.

- **Gate:** the code PR is merged, or the issue was closed as *not planned*. There is no override flag, and it refuses while any `ship/<n>-*` PR is still open.
- **Removes** the issue's worktree (it refuses if there are uncommitted or unpushed changes) and the local `ship/<n>-<slug>/*` branches. Removing the worktree also removes the local `docs/ship/<n>-<slug>/` folder, since `main` never has it.
- **Archives** the remote issue branch as the tag `ship-archive/<n>-<slug>` and then deletes the branch. The tag keeps the commits reachable, so the links in the References keep working.
- **Does not close the issue.** The code PR does. A split story is cleaned up on its own, per issue.
- **Lists everything** it will delete and asks first. Run it from the main checkout, never from inside the worktree it removes.

### ready

<!-- gen:cmd-cuevik-ship-ready -->

**Branch:** none  ·  **PR to:** none  ·  **Writes:** Nothing (report only)  ·  **You:** Fix the stories it flags

<!-- /gen:cmd-cuevik-ship-ready -->

`/cuevik-ship:ready [<id>…]` is the Product Owner's check before a story enters development: can a developer build it, and can anyone tell when it is done, without asking the author? It reads stories from GitHub issues or Azure DevOps Boards (with `--iteration`, `--area` or `--state` on Azure DevOps) and reports each as **Ready**, **Needs work** or **Blocked**:

- **From the fields:** description, acceptance criteria, size (Azure DevOps), parent, area and iteration, state. Field and type names come from the project's own config.
- **From reading it:** criteria a tester cannot check (adjectives, `etc.`, `should work`), open questions (`TBD`), a story too big for one piece of work (with a suggested split), dependencies named but not linked, and no user or reason.
- **Suggested rewrites** of weak criteria. A number the story does not give is asked for, never invented.

It is read-only: no branch, no PR, and no change to any work item. The report is in the chat.

---

## 12. Reference: cuevik-docs

Two commands for the source-of-truth documents named in `.cuevik/lineage.json`. `cuevik-start` and `cuevik-ship` both depend on this plugin, so it installs with them. Every command is `/cuevik-docs:<name>`.

### audit

<!-- gen:cmd-cuevik-docs-audit -->

**Branch:** none  ·  **PR to:** none  ·  **Writes:** A findings report  ·  **You:** Read the report

<!-- /gen:cmd-cuevik-docs-audit -->

Reads the project's documents once and runs three lenses over them:

- **Align.** Terms, goals, scope or acceptance criteria that do not cohere, and sections that are missing rather than wrong.
- **Drift.** Documents that contradict each other, the files on disk, or a decision already taken.
- **Absorb.** Two files that say the same thing twice, and which copy is better.

The lineage decides which documents are audited, and its upstream links decide which document wins a
disagreement. Each finding comes with where both sides say it, which one is right, the impact and
the exact fix. It changes nothing unless you add `fix`, which offers only the safe fixes (broken
links, stale dates, README transcription) as one PR. `/cuevik-ship:02-audit-prd` calls it.

### update

<!-- gen:cmd-cuevik-docs-update -->

**Branch:** `docs/update/<doc>`  ·  **PR to:** `main`  ·  **Writes:** The document, via PR  ·  **You:** Review and merge

<!-- /gen:cmd-cuevik-docs-update -->

Revises one source-of-truth document after its step has merged. Use it any time reality diverges from a document, instead of re-running the step.

- The document's owner role drafts the change, and its reviewers (from the lineage) approve the PR.
- It then builds a downstream checklist: every document built from the one you changed. Review each flagged document, and do not mark the checklist complete until all of them are reviewed.
- Frozen documents, such as `docs/BACKLOG.md`, are skipped, and cannot be updated: GitHub
  issues are the backlog after initiation.
- The checklist lives in the PR body: each downstream document is marked as needing an update
  or only a review, with the reason.

What a change to each document flags, from the default lineage:

<!-- gen:downstream -->

| When you change | It flags for review |
|---|---|
| `CONTRIBUTING.md` | nothing |
| `docs/PRODUCT.md` | `CONTRIBUTING.md`, `docs/PRD.md`, `docs/ARCHITECTURE.md`, `docs/TECH-STACK.md`, `docs/TEST-STRATEGY.md`, `docs/AI-TOOL-GUIDE.md`, `README.md` |
| `docs/PRD.md` | `CONTRIBUTING.md`, `docs/ARCHITECTURE.md`, `docs/TECH-STACK.md`, `docs/TEST-STRATEGY.md`, `docs/AI-TOOL-GUIDE.md`, `README.md` |
| `docs/ARCHITECTURE.md` | `CONTRIBUTING.md`, `docs/TECH-STACK.md`, `docs/TEST-STRATEGY.md`, `docs/AI-TOOL-GUIDE.md`, `README.md` |
| `docs/TECH-STACK.md` | `CONTRIBUTING.md`, `docs/TEST-STRATEGY.md`, `docs/AI-TOOL-GUIDE.md`, `README.md` |
| `docs/TEST-STRATEGY.md` | `docs/AI-TOOL-GUIDE.md`, `README.md` |
| `docs/AI-TOOL-GUIDE.md` | `README.md` |
| `README.md` | nothing |
| `docs/BACKLOG.md` | nothing |

<!-- /gen:downstream -->

---

## 13. Reference: cuevik-deck

One command, standalone. It needs no repository and opens no PR: it reads a Statement of Work, interviews you, and writes two files, a reviewed brief and a slide deck, to a folder you choose. Every command is `/cuevik-deck:<name>`.

### kickoff-meeting

<!-- gen:cmd-cuevik-deck-kickoff-meeting -->

**Branch:** none  ·  **PR to:** none  ·  **Writes:** `KICKOFF-BRIEF.md` and the deck  ·  **You:** Answer the questionnaire, approve the brief

<!-- /gen:cmd-cuevik-deck-kickoff-meeting -->

Reads the SoW (a file or pasted text) and pulls out the engagement: objectives, deliverables, scope, timeline and commercial model. It then runs a structured questionnaire one section at a time, pre-filled from the SoW so you confirm or correct rather than answer from scratch: engagement and scope, technical landscape, agile ways of working, non-functional requirements (with measurable targets), governance and expectations, and risks. It assembles the answers into `KICKOFF-BRIEF.md` for your approval, then renders a client-ready deck — PowerPoint by default, or Google Slides or Claude Design Slides on request. Both files land in the folder you name; nothing is committed, and no number is invented for a requirement — an unanswered target is marked `[TBD]` to resolve before the kickoff.

---

## 14. Command tables

### What each command does

| Command | Title | What it does |
|---|---|---|
| `/cuevik-start:00-bootstrap` | Bootstrap | Connects or creates the GitHub repo and, optionally, a project board, then lands the governance baseline in a reviewed PR. |
| `/cuevik-start:01-product-concept` | Product Concept | Drafts the product concept with you: what it is, who it is for and why it exists. |
| `/cuevik-start:02-product-requirements` | Requirements | Turns the concept into numbered, testable requirements (the PRD). |
| `/cuevik-start:03-architecture` | Architecture | Designs the system: components, data, integrations and the decisions behind them. |
| `/cuevik-start:04-tech-stack` | Tech Stack | Locks the approved technologies and the build, test and lint commands. |
| `/cuevik-start:05-test-strategy` | Test Strategy | Sets the test levels, coverage target, environments, NFR verification, quality owners and defect handling. |
| `/cuevik-start:06-ai-tool-guide` | AI Tool Guide | Sets the rules for AI coding assistants and generates the files each one reads. |
| `/cuevik-start:07-readme` | README | Replaces the boilerplate README with the project's real entry point. |
| `/cuevik-start:08-backlog` | Initial Backlog | Derives epics and stories from the product docs and files them as GitHub issues. |
| `/cuevik-start:09-finalize` | Finalize Governance | Removes the initiation-only rules from CONTRIBUTING.md and hands over the permanent ones. |
| `/cuevik-start:init` | Init | The one command to start: validates the folder, asks where stories and code live, runs the right setup lane, checks it and suggests the next command. |
| `/cuevik-start:status` | Status | Shows how far initiation has got, from what is merged on GitHub or Azure Repos. Read-only. |
| `/cuevik-start:cleanup` | Clean up | Deletes local `init/*` branches whose PR is merged, after listing them for your confirmation. |
| `/cuevik-start:express` | Express | The lean path for an MVP or spike: governance, a lean product concept and PRD, and the backlog, in one session and one PR. |
| `/cuevik-start:adopt` | Adopt | Takes an existing repo under the plugins: records the tracker and code host, and drafts the product concept, architecture and tech stack from what is already there. |
| `/cuevik-start:migrate` | Migrate | Brings an older repo's `.cuevik/` files up to the current contract versions in one reviewed PR. |
| `/cuevik-ship:01-brainstorm` | Brainstorm | Takes an idea or an existing issue, checks it is not a duplicate, and explores it until you can approve or reject it. |
| `/cuevik-ship:02-audit-prd` | Audit PRD | Checks the approved idea against the product docs and ratifies it into new or changed requirements. |
| `/cuevik-ship:03-create-backlog` | Create Backlog | Files the requirements as an epic and stories on GitHub, splitting the idea when it covers several. |
| `/cuevik-ship:04-plan-intent` | Plan Intent | States the problem and scope, before any solution, in the issue's own work folder. |
| `/cuevik-ship:05-design-spec` | Design Spec | Writes the spec: behaviour, data, rules and tests. |
| `/cuevik-ship:06-build-plan` | Build Plan | Turns the spec into a dependency-ordered task list that a fresh session can execute. |
| `/cuevik-ship:07-execute-plan` | Execute Plan | Builds the plan on a code branch and opens the code PR to `main`. |
| `/cuevik-ship:init` | Init | The developer's entry: validates the project, sets up sign-in and the worktree root, shows work in flight and open stories, and suggests the next command. Read-only. |
| `/cuevik-ship:ready` | Ready | Checks user stories before development and reports Ready, Needs work or Blocked, with suggested rewrites of weak acceptance criteria. Read-only. |
| `/cuevik-ship:cleanup` | Clean up | Removes the issue's worktree and local branches and archives the remote branch as a tag, after listing them for your confirmation. |
| `/cuevik-docs:audit` | Audit | Reads your docs once and reports gaps (Align), contradictions (Drift) and duplication (Absorb). |
| `/cuevik-docs:update` | Update | Updates one source-of-truth document through a reviewed PR, using its owner and reviewers from the lineage, and flags downstream documents. |
| `/cuevik-deck:kickoff-meeting` | Kickoff Meeting | Turns a Statement of Work into a project kickoff deck via a discovery questionnaire and a reviewed brief. |

### Branches and files (ship, docs and utility commands)

The ten numbered `cuevik-start` steps are not repeated here: see section 10. In `cuevik-ship`, `<n>` is the story number and `<slug>` its short name.

| Command | Branch | PR to | Writes | You |
|---|---|---|---|---|
| `/cuevik-start:init` | The lane's | `main` | Nothing itself; the lane it runs writes its own files | Answer its questions, then the lane's |
| `/cuevik-start:status` | — | — | Nothing (report only) | Read the report |
| `/cuevik-start:cleanup` | — | — | Deletes merged local `init/*` branches; after `09`, can relax the `main` ruleset | Confirm the list; keep or relax the ruleset |
| `/cuevik-start:express` | `init/express` | `main` | Governance files, `PRODUCT.md`, `PRD.md`, `BACKLOG.md`, issues | Interviews, approve, review and merge |
| `/cuevik-start:adopt` | `init/adopt` | `main` | `.cuevik/`, `PRODUCT.md`, `ARCHITECTURE.md`, `TECH-STACK.md`, tooling layer in `CONTRIBUTING.md` | Interviews, approve, review and merge |
| `/cuevik-start:migrate` | `init/migrate` | `main` | The two `.cuevik/` files, and the merge-order workflow if the repo has one | Approve, review and merge |
| `/cuevik-ship:01-brainstorm` | `ship/<n>-<slug>/01-brainstorm` | `ship/<n>-<slug>/issue` | Idea story (GitHub issue or Azure Boards work item) and brainstorming folder | Approve or reject, then merge |
| `/cuevik-ship:02-audit-prd` | `ship/<n>-<slug>/02-audit-prd` (cut from `main`) | `main` | `PRODUCT.md` and `PRD.md` changes | Review and merge |
| `/cuevik-ship:03-create-backlog` | — | — | GitHub issues: epic and stories | Approve the list |
| `/cuevik-ship:04-plan-intent` | `ship/<n>-<slug>/04-plan-intent` | `ship/<n>-<slug>/issue` | `intent.md` in the work folder | Review and merge |
| `/cuevik-ship:05-design-spec` | `ship/<n>-<slug>/05-design-spec` | `ship/<n>-<slug>/issue` | `spec.md` in the work folder | Review and merge |
| `/cuevik-ship:06-build-plan` | `ship/<n>-<slug>/06-build-plan` | `ship/<n>-<slug>/issue` | `plan.md` in the work folder | Review and merge |
| `/cuevik-ship:07-execute-plan` | `ship/<n>-<slug>/07-execute-plan` (cut from `main`) | `main` | The code | Review and merge the code PR |
| `/cuevik-ship:init` | — | — | Nothing (report only; the worktree root in your git config on your yes) | Run the command it suggests |
| `/cuevik-ship:ready` | — | — | Nothing (report only) | Fix the stories it flags |
| `/cuevik-ship:cleanup` | — | — | Worktree, local branches, archive tag | Confirm the list |
| `/cuevik-docs:audit` | — | — | A findings report | Read the report |
| `/cuevik-docs:update` | `docs/update/<doc>` | `main` | The document, via PR | Review and merge |
| `/cuevik-deck:kickoff-meeting` | — | — | `KICKOFF-BRIEF.md` and the deck | Answer the questionnaire, approve the brief |

---

## 15. Who owns which document

From the default lineage: who owns each document, who reviews a change to it, and what it is built from.

<!-- gen:doc-owners -->

| Document | Owner | Reviewers | Built from |
|---|---|---|---|
| `CONTRIBUTING.md` | Architect | Architect | `docs/TECH-STACK.md` |
| `docs/PRODUCT.md` | Product Owner | Product Owner | — |
| `docs/PRD.md` | Product Owner | Product Owner | `docs/PRODUCT.md` |
| `docs/ARCHITECTURE.md` | Architect | Architect, Product Owner | `docs/PRD.md` |
| `docs/TECH-STACK.md` | Architect | Architect | `docs/PRD.md`, `docs/ARCHITECTURE.md` |
| `docs/TEST-STRATEGY.md` | Architect | Architect, Product Owner | `docs/PRD.md`, `docs/ARCHITECTURE.md`, `docs/TECH-STACK.md` |
| `docs/AI-TOOL-GUIDE.md` | Architect | Architect | `docs/ARCHITECTURE.md`, `docs/TECH-STACK.md`, `docs/TEST-STRATEGY.md` |
| `README.md` | Architect | Architect | `docs/PRODUCT.md`, `docs/PRD.md`, `docs/ARCHITECTURE.md`, `docs/TECH-STACK.md`, `docs/TEST-STRATEGY.md`, `docs/AI-TOOL-GUIDE.md` |
| `docs/BACKLOG.md` | Product Owner | Product Owner | `docs/PRODUCT.md`, `docs/PRD.md`, `docs/ARCHITECTURE.md`, `docs/TECH-STACK.md`, `docs/TEST-STRATEGY.md`, `docs/AI-TOOL-GUIDE.md`, `README.md` |

<!-- /gen:doc-owners -->

---

## 16. Troubleshooting

A command stops with a message rather than guessing. Fix the cause and run it again. When in doubt, run `/cuevik-start:init` or `/cuevik-ship:init`: both say what is missing.

| You see | Cause and fix |
|---|---|
| `gh is not signed in` | Run `gh auth login`, then re-run. |
| An Azure DevOps sign-in error | Install the extension (`az extension add --name azure-devops`), then `az login`, or set `AZURE_DEVOPS_EXT_PAT`. `/cuevik-ship:init` checks both. |
| `jq` not found | The project's settings name a tracker or code host, which needs `jq`. Install it, then re-run. |
| `Error: <script> could not be run` | One of the plugin's bash scripts did not start, usually because there is no bash shell. On Windows, install Git for Windows, then re-run. |
| `cuevik supports GitHub and Azure Repos` | `origin` points at another host. Point it at GitHub or Azure Repos. |
| `Fixes AB#123` did not close the story | The repo is not connected to Azure Boards. In Azure DevOps: Project settings, Boards, GitHub connections, and add the repo. |
| `git cannot reach <url>` | On Azure Repos, `az login` does not sign `git` in. Use Git Credential Manager or a personal access token with Code (Read & write), then re-run. |
| `Governance: not enforced` in the setup PR | On Azure Repos the `init-order` policy could not be added (it needs *Edit policies*) or its pipeline could not run (no parallel job). Run the commands the PR gives once that is fixed. |
| `Could not read pull requests for <branch> from GitHub` | A code host query failed (`from Azure Repos` there), so there is no report: a guess would show merged steps as not started. Check the network and `gh auth status`, then re-run. |
| `gh cannot read Projects for <owner>` | Bootstrap goes on without a board and says so. To use a board, add the `project` scope in a local session (`gh auth refresh -s project`). Cloud sessions cannot reach Projects. |
| `Uncommitted changes detected` | A step starts from a clean working tree. Commit or stash, then re-run. |
| `Could not fast-forward main` | Local `main` has diverged, or there is no network. Fix the pull error, then re-run. |
| The previous step's PR must be open or merged first | The message names the step. Run that step and open its PR, then re-run. |
| You can be at most one step ahead | The previous step's PR is still open and an earlier step's PR is not merged. Merge that PR, then re-run. |
| The step is already complete | Its output is already final on `main`. Revise it with `/cuevik-docs:update`. |
| The step's branch already exists | A closed, unmerged PR leaves its branch behind. The step asks you to reuse it or delete it; it never picks another name. |
| `This folder is inside the git repo at <path>` | Run from the project repo's root, or move the folder out of the parent repo. Never delete a `.git` folder yourself. |
| `This folder has files but is not a git repo` | Commit the files to a repo yourself, then re-run. Bootstrap never commits your files. |
| The default branch is not `main`, or you lack admin rights | Every step uses `main`. Bootstrap changes a repo setting, so it needs admin rights. |
| `.cuevik/config.json is schemaVersion <n>` | The settings are older than the current plugins. Run `/cuevik-start:migrate` and merge its PR. |
| A setup PR is already open | Merge it, or close it and delete its branch, then re-run. |
| The board needs a single-select field named `Status` | Add that field to the board, choose another board, or choose no board. |
| You asked for a second step in the same session | One step per session (`04-tech-stack` may follow `03-architecture` in the same one). Start a new session for the next step. |

---

## 17. Known limits

- **Azure Boards writes are new.** They follow the GitHub ones (tags for labels, discussion comments, Markdown text) and are tested only against a stand-in for the Azure CLI. Text that a person wrote in HTML is never rewritten.
- **Agile only on Azure DevOps.** Scrum and CMMI are not supported yet.
- **Not yet run against a real Azure DevOps organisation.** The Azure Boards and Azure Repos support is tested with a stand-in for the Azure CLI. Expect fixes after first use.
- **Built, not yet run live:** `cuevik-start` steps `03` to `09`, `cleanup`, `express`, `adopt`, `init` and `migrate`, and every `cuevik-ship`, `cuevik-docs` and `cuevik-deck` command. Only `00` to `02` and `status` have run end to end on a real repo.
- **The merge-order check on Azure Repos** needs a pipeline agent and *Edit policies*. Without them it stays off until an administrator adds it.
- **GitHub Projects boards** need a local session. Linking a user-owned board to an organisation-owned repo, and copying another user's template board, are not yet tested.
- **Approval is process-enforced.** For solo work your own review is the gate. Nothing in GitHub enforces it.
- **`docs/BACKLOG.md` is a snapshot.** After setup, the tracker is the backlog.

---

## Version history

| Version | Date | Change |
|---|---|---|
| start 0.13.0 | 2026-12-03 | `cuevik-start` 0.13.0: a new project with code on Azure Repos runs the full setup or `express`, so the first-commit and `adopt` route is gone. `00-bootstrap` creates or connects the Azure Repos repo and sets up the `init-order` check as a pipeline and a required build-validation policy, leaving it off with an administrator's commands when it lacks the rights or an agent. `status` and `cleanup` read pull requests on Azure Repos; step PRs link their work items and delete their branch. `cuevik-ship` 0.17.2: the code host contract creates pipelines and build policies and reads a PR's policy checks. |
| 0.12.0 | 2026-12-03 | `cuevik-start` 0.12.0: a new project with stories in Azure Boards and code on GitHub runs the full setup or `express`. `00-bootstrap` asks where the stories live and records the `tracker`, then files the initiation Epic and Tasks in Azure Boards (no board question). `08-backlog` and `express` file Epics and User Stories there, with acceptance criteria in their field. Step PRs close their items with `Fixes AB#<n>`, and `status` cross-checks them in Azure Boards. `init` routes these projects to the full setup or `express`; only code on Azure Repos still uses a first commit and `adopt`. `cuevik-ship` 0.17.1: the tracker contract's `query` takes `--tag`. |
| 0.17.0 | 2026-12-03 | `cuevik-ship` 0.17.0: `01`, `02` and `03` run on Azure Boards. An idea is a User Story tagged `idea`; `03` files epics and stories as work items and links each story to its epic as its parent, which the `04` gate checks in place of the References `Epic:` line. A free description in `04` is filed as a Bug or User Story. `cuevik-start` 0.11.3: the tracker files a work item with no role label as a story. |
| 0.16.0 | 2026-12-03 | `cuevik-ship` 0.16.0 and `cuevik-start` 0.11.2: Azure Boards is no longer read-only. The tracker contract creates, edits, tags, comments on, closes and links work items, writing text as Markdown, with the acceptance criteria in their own field. `04` to `07` now put their labels (as tags) and 07's deviation comment on the work item. The code host contract can check, create and set the default branch of an Azure Repos repo, and link several work items to one PR. |
| 0.15.2 | 2026-12-02 | `cuevik-ship` 0.15.2: `04-plan-intent` resumed on a bug, a refactor or a split story (its `.../issue` branch made by `04` itself) no longer stops asking for an `Epic:` line or `story` label. The gate now takes a merged `01-brainstorm` PR, not the issue branch, as the sign that a story came through `03` |
| 0.15.1 | 2026-12-02 | `cuevik-ship` 0.15.1: on a GitHub project set up by `adopt`, whose stories carry no `story` label, `init` lists the open issues not labelled `epic` and suggests `04-plan-intent` for the first, instead of reporting no stories. `cuevik-start` 0.11.1: the tracker contract it ships says `list` may leave out `--label` on GitHub when `--search` is given |
| 0.15.0 | 2026-12-01 | `cuevik-ship` 0.15.0: on a project set up by `adopt`, which has no `docs/PRD.md`, `01`, `02` and `03` stop and point to `04-plan-intent #<n>` (a new idea is filed as a story issue first), and `init` suggests that path. `04` gates an adopted story without an `Epic:` line or `story` label, takes an `idea` issue and removes its label, and always writes a problem statement; `04` and `05` say once which documents the project lacks and carry on without them. `01` on a new idea and `03` on IDs now stop on Azure Boards too, as the gate already did for an issue number |
| 0.14.0 | 2026-12-01 | From the 2026-12-01 plugins review. `cuevik-ship` 0.14.0: after initiation it uses its own self-review checklist (`09-finalize` removes the one in `CONTRIBUTING.md`) until the team writes its review rules; `07-execute-plan` names Claude Code's built-in `code-review` skill and stops before building without it (a session with only the `code-review` plugin now stops there); `04`–`06` approve the work file and open its PR in one question. `cuevik-docs` 0.7.0: `update` asks the same single question. `cuevik-start` 0.11.0: the README links `TEST-STRATEGY.md` and `CONTRIBUTING.md`; ARCHITECTURE decisions get an Alternatives rejected column; `CONTRIBUTING.md` states the `main` ruleset, and `cleanup` offers to relax it once initiation is complete. `cuevik-deck` 0.5.1: the questionnaire asks at most four questions per call, and open questions in chat |
| 0.13.0 | 2026-12-01 | `cuevik-start` 0.10.0 and `cuevik-ship` 0.13.0: stories can live in Azure DevOps Boards (read-only) and code in Azure Repos, as well as on GitHub. New `init` in both plugins, `adopt` for existing projects and `ready` for the Product Owner. Config contract version 7: run `/cuevik-start:migrate` on older repos. The guides are rewritten as an overview and a walkthrough |
| 0.8.0 | 2026-11-12 | `cuevik-start` 0.8.0 and `cuevik-ship` 0.7.0: more of the fixed rules run as bash scripts that ship with the plugins instead of being worked out command by command in the session. `cuevik-start`'s `cleanup` decides which branches are safe to delete and deletes only those. `cuevik-ship` checks every gate (previous step merged, work file approved, right folder, no open PR), refreshes the References block in the issue, and runs `cleanup`. The commands and the rules are unchanged except for one difference: `cuevik-ship`'s `cleanup` refuses the whole cleanup, not just the worktree, when the worktree has uncommitted work. Guides and CI: the committed HTML and PDFs are rebuilt and compared in CI, and plugin prose no longer states a contract's schema version (0.7.1, 0.6.2) |
| 0.7.0 | 2026-11-12 | `cuevik-start` 0.7.0: `status` and the check that lets a step start are worked out by a bash script that ships with the plugin, in one run, instead of being worked out command by command in the session. The report and the rules are unchanged. It needs a bash shell: on Windows, Git for Windows. `cuevik-start` and `cuevik-ship` 0.6.1 (earlier): both read the board through one shared set of operations, and a `cuevik-start` step in a cloud session now skips the board instead of failing on it |
| 0.6.0 | 2026-11-11 | `cuevik-start` 0.6.0: everything a repo keeps about a step is stored under the step's name instead of its number, so a later renumbering changes nothing in a repo. Branches are `init/<name>` (`init/tech-stack`), and the story keys in the config (contract version 6) and the `steps` in the lineage (contract version 2) drop the two-digit prefix. Commands keep their numbers. Run `/cuevik-start:migrate` on older repos: it renames the keys and replaces the merge-order workflow, and PRs on the old numbered branches still count. `cuevik-ship` and `cuevik-docs` move to 0.6.0 for the new contracts |
| 0.5.0 | 2026-11-10 | `cuevik-start` 0.5.1: initiation steps can run one step ahead — start the next step while the previous step's PR is still open — with merge order, the up-to-date requirement and drift enforced by a `main` branch ruleset and an `init-order` status check that `00-bootstrap` now sets up. `cuevik-ship`, `cuevik-docs` and `cuevik-deck` move to 0.5.0 so all plugins share one version |
| 0.4.0 | 2026-11-05 | `cuevik-start` 0.4.0: the Express lane files no epic issues and gives its issues a native type (`Task` for `INIT-*`, `Feature` for `PRD-*`) where the organisation has issue types; config contract version 5 adds `backlogModel` (`epic-grouped` for the standard lane, `flat` for Express) — run `/cuevik-start:migrate` on older repos. `cuevik-ship`, `cuevik-docs` and `cuevik-deck` move to 0.4.0 so all plugins share one version |
| 0.3.0 | 2026-11-05 | `cuevik-start`: new `05-test-strategy` step (the old `05` to `08` are now `06` to `09`), the `express` and `migrate` commands, an optional project board. Config contract version 4: run `/cuevik-start:migrate` on older repos. `cuevik-ship` and `cuevik-docs` follow the new contract; the ship design step uses the test strategy |
| 0.2.1 | 2026-10-28 | `cuevik-ship` 0.2.1: fixes `03-create-backlog` frontmatter that did not parse |
| 0.2.0 | 2026-10-28 | First release, covering `cuevik-start` 0.2.0, `cuevik-ship` 0.2.0 and `cuevik-docs` 0.2.0 |
