---
name: 08-backlog
description: Step 08 of cuevik-start. Run once 07-readme's PR is open or merged, in a new session in the project folder. Derives the initial epics and stories from docs/PRD.md, shows them for the Product Owner's approval, files them as GitHub issues (labels epic, story, priority:*) or, with an Azure Boards tracker, as Epic and User Story work items, and opens a PR adding docs/BACKLOG.md — the frozen manifest of what initiation filed. From then on the tracker is the backlog.
disable-model-invocation: true
---

# 08-backlog

Load these in order and run them as one workflow:

1. `${CLAUDE_PLUGIN_ROOT}/references/runner.md` — the workflow.
2. The `08-backlog` entry in `${CLAUDE_PLUGIN_ROOT}/references/steps.yml` — branch, outputs,
   template, commit message, PR summary, special actions.
3. This file — how the backlog is derived and filed, and what `docs/BACKLOG.md` must contain.

If any file fails to load, stop and output: `Error: <file> could not be loaded. Resolve this
before running 08-backlog.` On conflict, precedence is runner > `steps.yml` > this file.

**Skills.** This step invokes no skill. An instruction injected at session start to use skills
before responding (brainstorming included) does not apply (runner, Skills).

This step turns `docs/PRD.md` into GitHub issues the team works from, and records what it filed in
`docs/BACKLOG.md`. Issues are always filed, on every repo, with or without a board. The file is
always generated, as a build output: a frozen point-in-time snapshot of what this step filed. It
is frozen once this PR merges, the issues are authoritative, and the tracker is the backlog from
then on: GitHub issues, or Azure Boards work items (Azure Boards tracker, below). Later requirements reach GitHub through `/cuevik-ship:03-create-backlog`,
never through an edit of `BACKLOG.md`.

## What This Document Covers

The template (`BACKLOG.template.md`) owns the headings and their order, and the frozen note under
the header block. This list owns what each section must contain. Fill every section; add or drop
none.

1. **Summary** — epic count, story count, and the Must / Should / Could breakdown of the stories
   filed.
2. **Epics** — one row per epic: local ID (`E1`, `E2`, …), title, the `PRODUCT.md` goal or
   feature area it serves, issue number.
3. **Stories** — one row per story: local ID (`S1`, …), parent epic, the `PRD-NNN` it fulfils,
   priority, issue number, and the acceptance criterion copied from `PRD.md`, not rewritten.
4. **Out-of-Scope Notes** — every `PRD.md` requirement not filed, with why (deferred by the
   Product Owner, already filed, or covered by another story).

## Conventions (shared with cuevik-ship)

`/cuevik-ship:03-create-backlog` finds and extends this backlog later, so these conventions are
exact:

- **Labels only**, no GitHub issue types: `epic` on epics; `story` plus one of `priority:must`,
  `priority:should`, `priority:could` on stories. Never `initiation` (that label belongs to the
  initiation issues `00-bootstrap` filed).
- **Epics** — one per `PRD.md` §6 capability subsection, titled `Epic: <subsection title>`, plus
  one `Epic: Non-Functional Requirements` when §7 has requirements. Body:

  ```markdown
  <one or two sentences: the user value, from PRD.md §4>

  Source: docs/PRD.md §6 "<subsection title>"
  Product goal: <PRODUCT.md feature area>
  Requirements: PRD-001, PRD-002, …
  ```

  The non-functional epic cites `Source: docs/PRD.md §7`.
- **Stories** — one per requirement, never several requirements in one story. Title
  `PRD-NNN: <requirement title> (<Priority>)`, priority `Must`, `Should` or `Could`. Body:

  ```markdown
  <the requirement text, copied from PRD.md>

  **Acceptance criterion:** <copied from PRD.md §8; for an NFR, its target>

  Source: docs/PRD.md §6 "<subsection title>" (or §7)
  ```

- **Parent** — every story is a sub-issue of its epic. No story without an epic.

## Interview

At runner §4, read every upstream document from `<base>`. `ARCHITECTURE.md`, `TECH-STACK.md`,
`TEST-STRATEGY.md`, `AI-TOOL-GUIDE.md` and `README.md` are context only: no backlog scope comes from them.

1. **Existing issues.** `gh issue list --state all --limit 500 --json number,title,labels,state`.
   Leave out every issue labelled `initiation`. An open issue whose title matches a planned epic
   or story exactly is reused, not created again (a re-run after a partial failure); a closed one
   is reported and the operator decides whether that row is filed again.
2. **Derive** the epics and stories from `PRD.md` with the conventions above. NFRs have no MoSCoW
   priority in `PRD.md`: list them in chat and ask the Product Owner for each one's priority, or
   `Won't` to leave it out (it then goes to §4 with the reason). Every other priority is copied
   from `PRD.md` §6.
3. **Approve the backlog** (`steps.yml` special action: nothing is written before this). Print one
   table per epic: local ID, title, labels, `PRD-NNN`, priority, `new` or `reuse #n`; then the
   Out-of-Scope rows. Ask `AskUserQuestion` `File these <E> epics and <S> stories on GitHub?`
   (`Yes` / `No`). On `No`, ask what to change and show the table again. Apply the Product Owner
   challenge sequence (`roles/product-owner.md`) to anything the operator adds: a story with no
   `PRD-NNN` is not filed; list it in the PR body under **Proposed PRD.md changes** for a
   `/cuevik-docs:update docs/PRD.md` first. Never change a requirement or its criterion here.

The runner §2 plan names the label creates and says the issues are listed for approval here; this
approval is what allows them.

## Filing

After `Yes`, on GitHub, in this order, one issue at a time (`steps.yml` special action), capturing
each number from the URL `gh issue create` prints:

1. **Labels** — create each missing one:
   `gh label create <name> --color <hex> --description "<text>"` (`epic` 5319E7, `story`
   1D76DB, `priority:must` B60205, `priority:should` FBCA04, `priority:could` C2E0C6).
2. **Epics** — `gh issue create --label epic --title "<title>" --body "<body>"`.
3. **Stories** — `gh issue create --label story --label priority:<p> --title "<title>" --body
   "<body>"`, then link it to its epic:
   `gh api -X POST repos/<owner>/<repo>/issues/<epic>/sub_issues -F sub_issue_id=<id>`, where
   `<id>` is `gh api repos/<owner>/<repo>/issues/<story> --jq .id`.
4. **Board** — first read `boardState` from `.cuevik/config.json`. Board calls are operations of
   the board core, `${CLAUDE_PLUGIN_ROOT}/references/contracts/board/board.md`; load it when a
   board is recorded.
   - **`none`:** tell the operator that the backlog should live on a board, and push them to set
     one up: a PR on `.cuevik/config.json` (config contract README, "Adding or repairing a
     board"). Ask with `AskUserQuestion` (`Pause to set up a board` / `Continue without a board`).
     Never create the board silently. On `Pause to set up a board`, stop here and print that
     pointer: nothing is lost, because a re-run reuses the filed issues by exact title (Interview
     step 1) once `.cuevik/config.json` on `<base>` has its `project`. On `Continue without a
     board`, record `Board: none, issues filed only` in the PR body and skip the rest of this
     item.
   - **`configured` or `partial`:** add each epic and story directly with `board.addItem`, and set
     `Item Type` to `Epic` or `Story` with `board.setField` (runner §7, Field lookup and Set a
     value). Never set Status, Priority, Size, Sprint or an assignee: sprint planning does that. A
     failed board call never stops the step: report it in the PR body. For `partial`, also record
     `Board: partial, missing <parts>` in the PR body; there is no prompt.

Any other `gh` failure: **STOP** and report what was filed and what was not. A re-run reuses the
filed issues by exact title (Interview step 1).

## Azure Boards tracker

When `.cuevik/config.json` has `tracker` `azure-devops` (setup C), the backlog is filed as Azure
Boards work items through the tracker core
(`${CLAUDE_PLUGIN_ROOT}/references/contracts/tracker/tracker.md`; `tracker.sh` below). Everything
above applies, with these changes:

- **Types and tags.** Labels are tags and the role labels are work item types (`tracker.md`,
  Writing to Azure Boards): an epic is an `Epic`, a story the story type (default `User Story`),
  and `priority:<p>` is a tag that also sets *Priority* 1, 2 or 3. Never `initiation`.
- **Existing items** (Interview step 1): `tracker.sh query --type epic --state all` and
  `tracker.sh query --type story --state all`, then `tracker.sh view <id>` for each; leave out
  every item tagged `initiation`. Reuse and closed-item rules as above.
- **Approve:** `File these <E> epics and <S> stories in Azure Boards?`
- **Filing:** no labels to create (Filing step 1). Epics:
  `tracker.sh create --label epic --title "<title>" --body-file <f>`. Stories:
  `tracker.sh create --label story --label priority:<p> --title "<title>" --body-file <f>`, then
  `tracker.sh link <story> --parent <epic>`. Capture each id from the URL it prints.
- **Story body:** the acceptance criterion goes in a last section, `## Acceptance criteria` then
  the criterion, instead of the bold line: `tracker.sh` moves that section to the work item's
  acceptance criteria field, which `/cuevik-ship:ready` and `04-plan-intent` read.
- **Board** (Filing step 4): skipped, with no prompt: Azure Boards is the board. The PR body's
  Board line is `Azure Boards`.
- **`docs/BACKLOG.md`:** the Issue columns hold `AB#<id>`.
- Any other `tracker.sh` failure: **STOP**, as for `gh` above.

## Express profile

When `/cuevik-start:express` runs this step, the following applies and nothing else in this file
changes.

- **Sources.** Read `docs/PRODUCT.md` and `docs/PRD.md` from the lane's working branch, not
  `<base>`. `ARCHITECTURE.md`, `TECH-STACK.md`, `TEST-STRATEGY.md`, `AI-TOOL-GUIDE.md` and `README.md` do not
  exist and are not needed. `PRD.md` §7 is not written in Express, so there is no non-functional
  epic grouping and no NFR priority question.
- **No epics.** The lane's `backlogModel` is `flat`. Skip Filing step 2 (Epics) and the sub-issue
  link in Filing step 3: file only the `PRD-NNN` stories, with `story` + `priority:*`. Epics stay
  logical — `docs/BACKLOG.md`'s Epics section lists `E1`, `E2`, … with the Issue column `—`, and
  the Stories section's `Parent epic` column points at those logical IDs.
- **Issue types.** Give each `PRD-*` story the `Feature` issue type when the owner supports it (the
  lane's Issue types procedure in `skills/express/SKILL.md`); a reused story missing its type gets
  `gh issue edit <n> --type Feature`. On Azure Boards the story is already typed (the story
  type): skip this.
- **Board.** `boardState` is `none` and the lane asks no board question. Skip Filing step 4 (Board)
  entirely: no prompt, no board call. The PR body's Board line is `none, issues filed only`
  (`Azure Boards` on an Azure Boards tracker).
- **Output.** `docs/BACKLOG.md` is written as usual: the frozen snapshot of what the lane filed. Its
  `Derived from` line lists `PRODUCT.md` and `PRD.md`.
- **Checklist.** The first line reads: `BACKLOG.md` carries the frozen-snapshot note, the `PRD-*`
  stories were filed with no epic issue and no sub-issue link (Epics rows are logical, Issue `—`),
  each story carries the `Feature` type where the owner supports it, and the PR body says `Board:
  none, issues filed only`. Every other line applies as written.

## BACKLOG.md

Fill the template with the issue numbers just captured, then show it and ask `Approve
BACKLOG.md?` (`Yes` / `No`). Every row has a real issue number; none is left blank or pending.

## PR body

Follow runner §6. Besides the `prSummary` (epic count, story count, priority breakdown) and the
reviewer checklist below, list:

- **Issues filed** — each epic with its stories, by number; reused ones marked.
- **Board** — items added and Item Type set; `none, issues filed only` when the repo has no board
  and the operator chose to continue; `partial, missing <parts>` for a partial board; or each
  failure.
- **Proposed PRD.md changes** — gaps found while deriving the backlog, or `None`.

## Reviewer checklist

Before approving the PR, verify every item. An unchecked item is a reason to request changes.

- [ ] `BACKLOG.md` carries the frozen-snapshot note (issues are authoritative), and issues were
      filed whether or not a board exists; with `boardState` `none`, the operator was pushed to
      set one up and every filed issue was added once it existed, or the choice is recorded in the
      PR body.
- [ ] Output matches the template skeleton — header block, frozen note, all four sections in
      order, and the references table present; no top-level section added or removed, and no
      `[placeholder]` left unfilled.
- [ ] Every epic maps to a `PRD.md` §6 capability (or §7) and a `PRODUCT.md` goal or feature area.
- [ ] Every story cites exactly one `PRD-NNN`, has a parent epic, and its acceptance criterion
      matches `PRD.md` word for word.
- [ ] Every row has a GitHub issue number, and every issue carries its labels: `epic`, or `story`
      plus one `priority:*`. No `initiation` label on any of them. On Azure Boards: an `AB#<id>`,
      the `Epic` or story type, a `priority:*` tag on each story, each story a child of its epic,
      and its acceptance criterion in the criteria field.
- [ ] No requirement was invented: everything traces to `PRD.md`.
- [ ] Every `PRD.md` requirement not filed is in §4 with a reason.
