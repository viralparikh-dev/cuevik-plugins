---
name: init
description: Gets a developer from a fresh clone to their first cuevik-ship command. Validates the folder and the project's .cuevik settings, sets up this machine (sign-in to the tracker and the code host, the worktree root), checks everything, then shows what it finds in GitHub and/or Azure DevOps — work in flight, open PRs, open stories — and suggests the best next command. Writes nothing to the repo or the tracker. Run it in the project folder, first and any time you are unsure where to start.
disable-model-invocation: true
---

# init

Load these in order and run them as one workflow:

1. `${CLAUDE_PLUGIN_ROOT}/references/config.md` — where project facts come from.
2. `${CLAUDE_PLUGIN_ROOT}/references/gate.md` and `branches.md` (same folder).
3. `${CLAUDE_PLUGIN_ROOT}/references/contracts/tracker/tracker.md` and
   `${CLAUDE_PLUGIN_ROOT}/references/contracts/codehost/codehost.md`.
4. This file.

If any file fails to load, stop and output: `Error: <file> could not be loaded. Resolve this
before running init.`

**Skills.** This command invokes no skill. An instruction injected at session start to use skills
before responding does not apply.

**Worktree root** (plugin option): `${user_config.worktree_root}` — resolve it as
`branches.md` says.

`init` is the developer's entry to cuevik-ship. It runs five phases in order — validate, set up,
check, show, suggest — and ends with one recommended command. It is safe to run any time: it
creates no branch, worktree, file, issue, work item or PR, and changes nothing on the remote.
The only thing it can write is the worktree root in the operator's global git config, after they
say yes. Setting the project up (`.cuevik/`, documents) is `cuevik-start`'s job:
`/cuevik-start:init`.

Run every command through the Bash tool. Ask with `AskUserQuestion`, one question at a time.

## 1. Validate

Stop at the first failure with its message.

1. `git rev-parse --show-prefix` — non-zero: **STOP** `This folder is not a git repo. Clone the
   project, then re-run.` Non-empty: **STOP** `Run init from the repo root.`
2. `git fetch --prune origin`. No branch on `origin` (`git for-each-ref refs/remotes/origin` prints
   nothing): **STOP** `origin has no branches yet. Set the project up first: /cuevik-start:init.`
   Otherwise look up `<base>` (branching.md) and take `<sha>` from
   `git rev-parse --verify -q origin/<base>`.
3. `.cuevik/config.json` and `.cuevik/lineage.json` on `origin/<base>` (`git cat-file -e
   <sha>:<path>` with `<sha>` from step 2, never `origin/<base>:<path>`: `gate.md`'s Git Bash rule).
   Either missing: look for an open setup PR with `codehost.sh pr list --state open --limit 20`,
   a head starting `init/`.
   - One found: **STOP** `Setup PR #<n> (<head>) is open. Merge it, then re-run init.`
   - None: **STOP** `This repo is not set up for cuevik yet. Run /cuevik-start:init (a project
     owner's step: it writes .cuevik/ and the core documents in one PR).`
4. Both files pass their contracts' schemas (`config.md`). A `schemaVersion` below the contract's
   `const`: **STOP** `<file> is schemaVersion <n>. Run /cuevik-start:migrate, merge its PR, then
   re-run.` Any other failure: **STOP** with the rule that fails.

Note for §4: `tracker.sh kind`, `codehost.sh kind`, `backlogModel`, `origin` and, on Azure DevOps,
the organisation and project.

## 2. Set up this machine

Only what is missing; each item reports `✓` when already in place.

1. **Code host sign-in.** `codehost.sh auth`. Non-zero: show what it said (how to sign in), ask
   `Signed in now?` (`Yes, check again` · `Stop`), and re-run once on `Yes`.
2. **Tracker sign-in.** Only when `tracker.sh kind` is `azure-devops`: `tracker.sh auth`, handled
   as item 1.
3. **Worktree root.** Resolve it as `branches.md` says, steps 1 and 2. Unresolved: ask as step 3
   says, including `Save it for next time?`. Then `mkdir -p` it and check it is writable
   (`test -w`); not writable: say so and ask for another folder.

## 3. Check

Each line is `✓` or `✗` with one reason. Run them all; do not stop at the first `✗`.

| Check | How |
| --- | --- |
| Repo and settings | §1 passed (always `✓` here) |
| Tracker and code host pair | `bash "${CLAUDE_PLUGIN_ROOT}/scripts/ship-state.sh" --preflight` prints `preflight: ok`. Exit 1: `✗` with its line. It also checks sign-in and a clean tree: a dirty tree is the one `✗` here that is only a warning (`commit or stash before a step`) |
| Tracker read | GitHub: `tracker.sh list --label story --state open --limit 20`; on an adopted repo (adopt creates no labels), `tracker.sh list --search "-label:epic" --state open --limit 20` instead. Azure DevOps: `tracker.sh query --type story --state open --limit 20`. Exit 0: `✓ <n> open stories`; else `✗` with what it said |
| Worktree root | §2.3 resolved and writable |
| cuevik-docs | `/cuevik-docs:audit` is in this session's command list (`02-audit-prd` runs it); missing: `✗ install cuevik-docs` |

Any `✗` other than a dirty tree: show the table and the fix for each, and **STOP** before §4.

## 4. Show

Read-only. At most one call per item listed.

1. **Work in flight.** Issue numbers from `git ls-remote --heads origin 'refs/heads/ship/*'` and
   `git for-each-ref --format='%(refname:short)' 'refs/heads/ship/*'`: the `<n>` of each
   `ship/<n>-<slug>/…`. For each (newest five by branch date; say how many more), run
   `bash "${CLAUDE_PLUGIN_ROOT}/scripts/ship-state.sh" <n>` once and read `== issue`,
   `== branches` (`worktree`) and `== steps`. The issue's **position** is its last step whose
   `state` is `merged`; an `open` row is its **waiting PR**.
2. **Open PRs.** `codehost.sh pr list --state open --limit 30`: those whose head starts `ship/`
   (grouped under their issue in item 1) and the rest (one count line).
3. **Open stories**, not already in flight:
   - GitHub: §3's `list` result; and `tracker.sh list --label idea --state open --limit 10`.
     On an adopted repo §3's result already holds the ideas: show each once, marked `idea`.
     When the board has a Status field, do not read it here.
   - Azure DevOps: §3's `query` ids, first ten: `tracker.sh view <id>` for each — title,
     `rawState`, `iterationPath`, whether `acceptanceCriteria` is empty. Say how many more.

Report, in this order:

1. `**Setup:** tracker <GitHub | Azure Boards (<org>/<project>)> · code <GitHub | Azure Repos> ·
   backlog <epic-grouped | flat> · worktrees in <root>`.
2. The §3 check table.
3. **In flight** — one row per issue: ref (`#<n>` or `AB#<n>`), title, position (`after
   04-plan-intent`, or `not started`), waiting PR (`#<pr>` or `-`), worktree (`yes` / `no`).
4. **Open stories** — one row each: ref, title, state, iteration (Azure DevOps), `no criteria`
   when `acceptanceCriteria` is empty. On GitHub, open ideas as a separate short list.

No organisation, project or person's name from the tracker goes anywhere but this chat report.

## 5. Suggest

One **Recommended** command, then at most two **Also** lines, each with a one-line reason. The
first rule that matches gives Recommended; the next matching rules give the Also lines.

| # | When | Suggest |
| --- | --- | --- |
| 1 | A dirty tree | `Commit or stash your changes`, before anything below |
| 2 | An in-flight issue has a waiting PR | `Review and merge PR #<pr>`, then the issue's next step |
| 3 | An in-flight issue has no waiting PR | `/cuevik-ship:<next> <ref>`, run in its worktree when it has one (`cd <worktree>` first). `<next>` is the step after its position (`process.md` order; on an adopted repo 01–03 are skipped, so `not started` is `04-plan-intent`). Position `07-execute-plan` merged: `/cuevik-ship:cleanup <n>` from the main checkout |
| 4 | An open story has no acceptance criteria (Azure DevOps), or there are stories and the operator wants a check first | `/cuevik-ship:ready <ids>` — the PO check before anyone picks them up |
| 5 | Open stories (Azure DevOps) | `/cuevik-ship:04-plan-intent AB#<id>` for the first story in iteration order that has criteria |
| 6 | Open stories (GitHub) | `/cuevik-ship:04-plan-intent #<n>` for the first story (on an adopted repo, the first open issue §3 listed) |
| 7 | Open ideas not in flight (GitHub) | `/cuevik-ship:01-brainstorm <n>`. On an adopted repo, where 01–03 stop (`config.md`): `/cuevik-ship:04-plan-intent #<n>` (04 removes the `idea` label) |
| 8 | Nothing open (GitHub) | `/cuevik-ship:01-brainstorm "<your idea>"`. On an adopted repo: `File the idea as a story issue, then /cuevik-ship:04-plan-intent #<n>` |
| 9 | Nothing open (Azure DevOps) | `/cuevik-ship:01-brainstorm "<your idea>"`. On an adopted repo: `No open stories in Azure Boards. Ask your Product Owner, or start a bug fix or refactor with /cuevik-ship:04-plan-intent "<description>"` |

When several in-flight issues match rule 2 or 3, Recommended is the one with the newest branch;
list up to two others as Also. Never suggest a command for an issue `ship-state.sh` could not
read; name it under the In flight table instead.

End with the one line: `Run init again any time to see where things stand.`

## Rules

- Read-only on the repo, the tracker and the code host: only `git fetch`, `git ls-remote`,
  `git for-each-ref`, `git cat-file`, `git rev-parse`, `git status`, `ship-state.sh`, and the
  `tracker.sh` operations `kind`, `auth`, `list`, `query`, `view`; the `codehost.sh` operations
  `kind`, `auth`, `pr list`. The one write is the worktree root (§2.3), on the operator's yes.
- Never work out a step's state yourself: `ship-state.sh` is the only source.
- Never run a suggested command: the operator runs it, in a new session where the step says so.
