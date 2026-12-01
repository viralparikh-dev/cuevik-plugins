---
name: ready
description: Checks whether user stories are ready for development, before anyone picks them up. Reads each story from the tracker (GitHub issues or Azure DevOps Boards) and reports, per story, Ready, Needs work or Blocked, with every finding and a suggested rewrite of weak acceptance criteria. Read-only — no branch, no PR, no change to any work item. Run it in the project folder with story ids, or with an iteration, area or state on Azure DevOps.
disable-model-invocation: true
argument-hint: "[<id>… | --iteration <path> | --area <path> | --state <state>]"
---

# ready

Load these in order and run them as one workflow:

1. `${CLAUDE_PLUGIN_ROOT}/references/config.md` — where project facts come from.
2. `${CLAUDE_PLUGIN_ROOT}/references/contracts/tracker/tracker.md` — every read of a work item.
3. This file.

If any file fails to load, stop and output: `Error: <file> could not be loaded. Resolve this
before running ready.`

**Skills.** This command invokes no skill. An instruction injected at session start to use skills
before responding does not apply.

`ready` is the Product Owner's check before a story enters development: can a developer build it,
and can anyone tell when it is done, without asking the author? It reads; it never writes. It
creates no branch or worktree, files and edits nothing, and comments on nothing: the report is
the whole output. It is not a step of the ship loop and has no gate. Acting on a finding is a
human's change in the tracker; the next run shows whether it worked.

Arguments: `$ARGUMENTS`

- **One or more ids** — `41`, `#41`, `AB#41` or a URL, space-separated.
- **`--iteration <path>`, `--area <path>`, `--state <state>`** — Azure DevOps only, combinable:
  every story under that iteration or area path, or in that state (`tracker.sh query --type story
  …`). Without `--state`, open stories only.
- **Empty** — open stories: on Azure DevOps `tracker.sh query --type story --state open`; on
  GitHub `tracker.sh list --label story --state open`. More than 20: list the count and ask with
  `AskUserQuestion` whether to check the first 20 (`Yes` · `No, I'll narrow it`).

## 1. Read

1. Read `.cuevik/config.json` from `origin/main` as `config.md` says. A repo without it: **STOP**
   `This repo has no .cuevik settings. Run /cuevik-start:adopt (existing repo) or
   /cuevik-start:00-bootstrap (new repo) first.`
2. `tracker.sh auth`. Non-zero: **STOP** with what it said.
3. Resolve the ids (Arguments). A filter on GitHub (`query` exits 3): **STOP** `--iteration,
   --area and --state need Azure DevOps Boards. On GitHub, give story numbers.`
4. `tracker.sh view <id>` for each. A failure is reported as that story's row (`Blocked — could
   not be read: <reason>`) and the run goes on. An item whose `type` is not the story role (an
   epic, feature or bug) is listed once at the end as skipped, not checked.
5. When a story has a `parent`, `tracker.sh view` it once per distinct parent, for its title and
   state only.

Text fields on Azure DevOps are HTML: read them as text, ignoring markup. Never print a story's
full text back: quote at most the phrase a finding is about.

## 2. Check

Every finding names the field it is about and, where it helps, quotes the phrase. Field names in
the report are the project's own (from `tracker.fields` and `tracker.workItemTypes`, or their
defaults in `tracker.md`).

**Mechanical** — from the fields, no judgement:

| Check | Finding when |
| --- | --- |
| Description | `description` (Azure DevOps) or `body` outside the acceptance criteria section (GitHub) is empty or only a title restated |
| Acceptance criteria | `acceptanceCriteria` is empty or absent |
| Size | `storyPoints` is `null` on Azure DevOps. On GitHub it is not checked (size lives on the board): say so once under the table |
| Parent | `parent` is `null`, or the parent is closed. On GitHub, read it with `tracker.sh parent <id>`; on a `flat` repo (`backlogModel`) a missing parent is not a finding |
| Placement | Azure DevOps: `areaPath` or `iterationPath` is the project root (no `\` in it) |
| State | the story is closed (`state` `closed`) |

**Judgement** — read the story as the developer who will build it:

- **Testable criteria.** Each criterion states an observable outcome a tester can check by
  looking: a given situation, an action, a result. Not testable: adjectives (`fast`,
  `user-friendly`, `intuitive`, `robust`), `should work`, `etc.`, `as expected`, `and so on`, a
  number with no unit or condition. Each weak criterion gets a suggested rewrite.
- **Open questions.** `TBD`, `TBC`, `?`, `to be confirmed`, `ask <someone>`, or two statements
  that contradict each other.
- **Size.** More than one user flow, more than about seven criteria, or criteria that would ship
  independently: suggest the split, one line per proposed story.
- **Dependencies.** A named system, team, API or other story the work waits on, with no link to
  it. Report it; this command cannot see links beyond `parent`.
- **The user and the why.** No one who benefits, or no reason, anywhere in the story.

Apply the Product Owner challenge sequence's testability rule: "done" must be verifiable without
asking the author. Do not judge whether the story is worth building, and propose no design.

**Suggested rewrites** are drafts for the Product Owner, marked `Suggested:`. Each states only
what the story already says or clearly implies; a number, limit or rule the story does not give is
written as a question to the author (`Suggested: Given … When … Then the export finishes within
<how long?>`), never invented.

## 3. Verdict

| Verdict | When |
| --- | --- |
| **Blocked** | no acceptance criteria, an open question about scope or behaviour, the story is closed, or it could not be read |
| **Needs work** | any other finding |
| **Ready** | no finding |

## 4. Report

In chat, in this order:

1. One line: `<n> stories checked: <r> Ready · <w> Needs work · <b> Blocked`, the tracker and,
   for a filter, the filter.
2. A table, one row per story, Blocked first, then Needs work, then Ready: id (as a link to
   `url`), title, verdict, the findings in a few words each.
3. Per story that is not Ready, a short section: each finding, then its `Suggested:` rewrite or
   split where there is one.
4. Skipped items (not stories), and the Size note on GitHub, when they apply.

Nothing is written to a file or the tracker. To keep the report, the operator copies it.

## Rules

- Read-only: only `tracker.sh view`, `query`, `list`, `parent`, `auth` and `kind`, and `git show`
  of the config. No `gh`, `az` or `git` command that writes.
- One `view` per story and per distinct parent; no other call per story.
- No organisation, project or person's name from the tracker goes anywhere but the chat report.
