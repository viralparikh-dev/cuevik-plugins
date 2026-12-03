# Cuevik Plugins — Overview

**Plugins:** cuevik-start 0.13.0, cuevik-ship 0.17.2, cuevik-docs 0.7.0, cuevik-deck 0.5.1  ·  **Marketplace:** cuevik-plugins  ·  **Author:** Viral Parikh

Claude Code plugins for a dev team that builds with AI. They take a project, new or already running, from setup to a merged code PR, in four steps: init, set up, ready and ship. They work in three setups: A, stories and code on GitHub; B, stories and code on Azure DevOps; C, stories in Azure DevOps Boards with code on GitHub. Claude drafts each document and change, and a person approves it before it counts.

---

## What you get

### Cuevik Start

Set a project up once. One command asks where your user stories and code live, then runs the right setup: ten guided steps or a lean version for a new project, or one step that takes an existing project on and documents it from its code.

### Cuevik Ship

Deliver one user story at a time, from idea or existing story to reviewed code: intent, design, plan and build, each approved before the next starts.

### Cuevik Docs

Keep the documents that define the project honest: audit them for gaps, contradictions and repeats, and change any of them through the same review.

### Cuevik Deck

Turn a Statement of Work into a project kickoff deck, through a discovery questionnaire and a reviewed brief.

## Supported setups

### All on GitHub

User stories in GitHub issues, with an optional project board. Code on GitHub.

### All on Azure DevOps

User stories in Azure DevOps Boards. Code in Azure Repos.

### Azure Boards and GitHub Repo

User stories in Azure DevOps Boards. Code on GitHub.

## The whole cycle

![The whole cycle: kickoff deck, then init, set up, ready and ship, with Cuevik Docs alongside](img/overview-cycle.svg)

Every step ends in a change a person approves. Nothing happens without a yes, and nothing counts until it is approved. Stories in Azure DevOps Boards get the same writes as GitHub issues, and the finished code closes them.

## Built for small teams

Small teams and solo developers. One person is often the Product Owner, the Architect and the team lead, and switches hats during the day. The plugins name roles, not people: the Product Owner owns what gets built, the Architect owns how. One person can hold every role.

## A new project

![New project: init, then the full setup or Express in any setup; then ready and ship](img/flow-new-project.svg)

- **All on GitHub.** The full setup documents the project in ten reviewed steps. Express does a lean version in one session for an MVP or spike, and the remaining steps can follow later.
- **All on Azure DevOps.** The full setup or Express too. `00-bootstrap` creates or connects the Azure Repos repo and sets up the same review-order check, run by Azure Pipelines.
- **Azure DevOps Boards with code on GitHub.** The full setup or Express, as on GitHub, with the initiation items and the backlog filed in Azure Boards.

## An existing project

![Existing project: init reads what is there; adopt, migrate or carry on; then ready and ship](img/flow-existing-project.svg)

- **Code, but not on Cuevik yet.** Adopt documents what is already there and changes nothing about how the team works: the stories stay the requirements, and the README, settings, boards and work items are left alone.
- **Set up with an older plugin version.** Init spots it and names migrate.
- **Already set up.** Each developer runs the ship init to see what is in flight and what to pick up next.
- **A new idea on an adopted project** is written as a story first, then starts at the intent step: the brainstorm path runs only on a project set up from scratch.

## Every command

### Cuevik Start

| Command | What it does |
|---|---|
| `/cuevik-start:init` | The one command to start a project, new or existing: asks where stories and code live, runs the right setup and suggests what to do next. |
| `/cuevik-start:00-bootstrap` | Connects your GitHub repo and sets working rules. |
| `/cuevik-start:01-product-concept` | Captures what the product is, who it is for and why. |
| `/cuevik-start:02-product-requirements` | Turns the concept into testable requirements. |
| `/cuevik-start:03-architecture` | Designs how the system fits together, and why. |
| `/cuevik-start:04-tech-stack` | Chooses and locks the technologies to be used. |
| `/cuevik-start:05-test-strategy` | Sets how the product will be tested and who owns quality. |
| `/cuevik-start:06-ai-tool-guide` | Sets the rules AI coding assistants must follow. |
| `/cuevik-start:07-readme` | Writes the project's front page, ready to share. |
| `/cuevik-start:08-backlog` | Breaks the requirements into a prioritised backlog. |
| `/cuevik-start:09-finalize` | Hands over permanent rules and closes out setup. |
| `/cuevik-start:express` | The lean setup for an MVP or spike: working rules, a lean concept and requirements, and a backlog in one session. |
| `/cuevik-start:adopt` | Takes an existing project on: records where its stories and code live, and drafts its product concept, architecture and tech stack from what is already there. |
| `/cuevik-start:status` | Shows how far project setup has got. |
| `/cuevik-start:cleanup` | Tidies up after setup is complete. |
| `/cuevik-start:migrate` | Brings an older project up to date with the current plugin versions. |

### Cuevik Ship

| Command | What it does |
|---|---|
| `/cuevik-ship:init` | Gets a developer ready and shows what to work on next. |
| `/cuevik-ship:ready` | Checks that user stories are clear and testable before development starts. |
| `/cuevik-ship:01-brainstorm` | Explores a new idea and decides if it goes ahead. |
| `/cuevik-ship:02-audit-prd` | Checks the idea against the requirements. |
| `/cuevik-ship:03-create-backlog` | Turns approved requirements into tracked work. |
| `/cuevik-ship:04-plan-intent` | States the problem and scope before any solution. |
| `/cuevik-ship:05-design-spec` | Writes the design: behaviour, data and tests. |
| `/cuevik-ship:06-build-plan` | Turns the design into an ordered list of tasks. |
| `/cuevik-ship:07-execute-plan` | Builds the plan and delivers it for review. |
| `/cuevik-ship:cleanup` | Tidies up once the work is delivered. |

### Cuevik Docs

| Command | What it does |
|---|---|
| `/cuevik-docs:audit` | Reviews documents for gaps, contradictions and repeats. |
| `/cuevik-docs:update` | Changes a core document through the same review. |

### Cuevik Deck

| Command | What it does |
|---|---|
| `/cuevik-deck:kickoff-meeting` | Turns a Statement of Work into a project kickoff deck. |
