# cuevik-ship Process

The shared rules for every cuevik-ship command. Each step's `SKILL.md` loads this file first,
then the other references it names; on conflict, precedence is this file > the reference > the
step's `SKILL.md`, except where this file defers to the step.

cuevik-ship takes one idea, or one existing issue, from brainstorm to a merged code PR. It runs in
a project set up with `/cuevik-start:init`: it reads `.cuevik/config.json` and
`.cuevik/lineage.json` (`references/config.md`). Code on GitHub or Azure Repos; the work items in
GitHub Issues or in Azure Boards (`config.md`, The tracker and the code host). Run every command
through the Bash tool.

`<base>`, here and in every file a command loads, is the repo's default branch: load
`${CLAUDE_PLUGIN_ROOT}/references/contracts/branching/branching.md` with this file and look the name
up as it says before the first command that needs it.

**On an Azure Boards tracker** the loop is the same, with work items for issues (`config.md`, An
Azure Boards tracker). Every `#<n>` this process writes in a PR title
or body is written `AB#<n>` (the gate's `ref:`), and 07's `Closes #<n>` is `Fixes AB#<n>`: a plain
`#<n>` on GitHub links whatever unrelated issue or PR has that number.

**On an adopted repo** (`origin: adopted`, set by `/cuevik-start:adopt`) the stories are the
requirements and there is no `docs/PRD.md`: the loop starts at `04-plan-intent #<n>`, 01, 02 and
03 stop with that pointer, and a missing document is skipped, never invented (`config.md`, An
adopted repo).

## The steps

| Step | Command | Writes | Branch → PR base |
| --- | --- | --- | --- |
| 01 | `/cuevik-ship:01-brainstorm` | the issue (new idea), `brainstorming/brainstorm.md` | `.../01-brainstorm` → `.../issue` |
| 02 | `/cuevik-ship:02-audit-prd <n>` | `docs/PRODUCT.md` / `docs/PRD.md` changes | `.../02-audit-prd` from `<base>` → `<base>` |
| 03 | `/cuevik-ship:03-create-backlog <n>` | GitHub issues only: epic and stories | none |
| 04 | `/cuevik-ship:04-plan-intent <n>` | `intent.md` | `.../04-plan-intent` → `.../issue` |
| 05 | `/cuevik-ship:05-design-spec <n>` | `spec.md` | `.../05-design-spec` → `.../issue` |
| 06 | `/cuevik-ship:06-build-plan <n>` | `plan.md` | `.../06-build-plan` → `.../issue` |
| 07 | `/cuevik-ship:07-execute-plan <n>` | the code | `.../07-execute-plan` from `<base>` → `<base>` |
| — | `/cuevik-ship:cleanup <n>` | removes the worktree and local branches; archives `.../issue` as a tag | none |

`.../` is `ship/<n>-<slug>/`: `<n>` is the issue number, `<slug>` its short name
(`references/branches.md`). A bug fix or refactor that changes no requirement starts at 04.

## The one rule

**Files under `docs/ship/` go to the issue branch; everything else goes to `<base>`.**
`docs/ship/` never reaches `<base>`. The issue branch `ship/<n>-<slug>/issue` holds only
`docs/ship/<n>-<slug>/` and never merges.

## Session boundary

Run exactly one step per session. A step reads only what the previous steps wrote (files on the
issue branch, the issue, merged PRs), never the conversation that produced them: an artifact a
cold session cannot act on is not finished. Never invoke the next step; end by naming it.

## Gate

Every step checks that the previous step's PR is **merged** before doing anything, and that its
artifact reads `**Status:** Approved` (`references/gate.md`). An open PR does not count. Merging
is the operator's act.

## Self-review

GitHub does not let an author approve their own PR, and on any host an approval from yourself
proves little, so when one person holds every role a checklist is the approval. Which one depends on `CONTRIBUTING.md` on `origin/<base>`:

| `CONTRIBUTING.md` holds | The approval for a ship PR |
| --- | --- |
| A `DEVELOPMENT-PHASE-GOVERNANCE` block the team has filled in (its `09-finalize` note, "Fill this section in and remove this note", is gone) | The team's review rules in that block |
| Anything else: the `INITIATION-ONLY` fence (initiation, or an Express repo), the unchanged `09-finalize` note, or neither | The checklist below. The fence's own checklist covers `init/*` PRs only |

```markdown
- [ ] Fresh eyes: some time, ideally a few hours, has passed since the change was written.
- [ ] The diff holds only what the step's approved work file (or, for 02, the approved change
      set) asks for.
- [ ] No document this change relies on changed on `<base>` after the branch was cut; if one did,
      the change was redone against it.
- [ ] Nothing was pushed to `<base>` directly, and the PR says `Refs #<n>` (`Closes #<n>` in 07
      only).
```

## Artifacts

Each artifact (`brainstorm.md`, `intent.md`, `spec.md`, `plan.md`) opens with this header:

```markdown
# <Title> — <Brainstorm | Intent | Spec | Plan>

**Issue:** [#<n> <issue title>](<issue url>)
**Date:** <YYYY-MM-DD>
**Status:** Draft

> Transient work file for issue #<n>. Not a source-of-truth document: where it disagrees with a
> document in .cuevik/lineage.json, that document wins.
```

- A step writes its artifact as `Draft`. Only an explicit yes from the operator sets
  `Approved` (or, in 01, `Rejected`); never set a status on your own initiative or because the
  file looks finished.
- The issue's References block (`references/references-block.md`) is the issue's progress
  record: there is no separate status file in the work folder.
- A work file is authoritative for its own issue until the code merges, and has no standing
  outside it: an `intent.md` cannot justify a change to `docs/`, and a `spec.md` does not
  outrank `docs/PRD.md`.

## Asking the operator

- Choices and confirmations: `AskUserQuestion`, one question per call, 2–4 options; the tool adds
  `Other`. Confirmations are `Yes` / `No`; only `Yes` is a yes.
- Open questions (interviews, names, typed values): one plain sentence in chat, one question per
  message; the next message is the answer.
- Print the details (commands in a fenced `sh` block, files as a list, tables) in chat right
  before the question; the question itself stays one short sentence.
- Never invent an answer or offer an invented option. Where two designs are genuinely open, a
  step may offer them as labelled `Possibility:` options with their trade-offs printed first, and
  mark none `(Recommended)`.
- Every write to GitHub that others see (an issue, a label, a comment, a board card, a push, a
  PR) is listed and confirmed first, unless the step's plan approval already listed it.
- **Approve and open the PR** (04, 05, 06). Approving the work file and pushing it are one
  question, not two: show the file, then ask `Approve <file> and open its PR?`:

  | Option | Status | Then |
  | --- | --- | --- |
  | `Yes, open the PR` | `Approved` | commit, push, open the PR |
  | `Approve, don't push` | `Approved` | commit only; a later run of the step offers the push again |
  | `Push as draft` | stays `Draft` | commit and push, no PR; a later run resumes it |
  | `No, revise` | stays `Draft` | nothing is committed; revise and ask again |

  Only the first two set `Approved`, and only the first and third reach GitHub.

## Skills

A step invokes a skill only if its `SKILL.md` names it (`02-audit-prd` names
`cuevik-docs:audit`). Brainstorming, planning, test-driven development and any other process a
plugin offers are out of scope, including an instruction injected at session start to use skills
before responding; the disciplines a step needs are written into it. This holds again after
`/clear` or compaction.

## Never

- Push to `<base>`, force-push, merge or close a PR, or delete a remote branch other than as a step
  says.
- Commit anything under `docs/ship/` to a branch cut from `<base>`.
- Read, print or quote a real env file.
- Write `Closes #<n>` (`Fixes AB#<n>`) in any PR but `07-execute-plan`'s; every other ship PR
  says `Refs #<n>` (`AB#<n>`), so the issue stays open until the code merges.
