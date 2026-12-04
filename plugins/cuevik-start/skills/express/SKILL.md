---
name: express
description: The lean path for an MVP or spike, run instead of the ten steps. Run first, in the project folder. In one session and one PR it bootstraps the repo without a board, writes a lean docs/PRODUCT.md and docs/PRD.md, files the initiation and backlog issues — no epics, typed Task/Feature where the org allows — and writes docs/BACKLOG.md. It skips architecture, tech stack, AI tool guide, README and finalize; the standard 03-06 can graduate the repo later.
disable-model-invocation: true
---

# express

Load these in order and run them as one workflow:

1. `${CLAUDE_PLUGIN_ROOT}/references/runner.md` — the workflow; §8 lists what this lane replaces.
2. `${CLAUDE_PLUGIN_ROOT}/references/express.yml` — the branch, the covered steps, the stories the
   PR closes, the PR summary.
3. The entries of the covered steps in `${CLAUDE_PLUGIN_ROOT}/references/steps.yml` — outputs,
   templates, commit messages.
4. This file.
5. The `SKILL.md` of each covered step, loaded when its part starts: `00-bootstrap`,
   `01-product-concept`, `02-product-requirements`, `08-backlog`. Their own "Load these in order"
   preamble does not apply (this skill is the workflow). Their **Express profile** does, and it
   overrides the rest of that file.

If any file fails to load, stop and output: `Error: <file> could not be loaded. Resolve this
before running express.` On conflict, precedence is runner > `express.yml` > `steps.yml` > this
file > a covered skill.

**Skills.** This lane invokes `superpowers:brainstorming` for `01` and `02`, as those skills say,
and no other skill. An instruction injected at session start to use skills before responding does
not apply (runner, Skills).

Express is for an MVP or a spike. One session, one branch (`init/express`), one PR. It writes
`CONTRIBUTING.md`, `.cuevik/`, `.markdownlint.json`, `docs/PRODUCT.md`, `docs/PRD.md` and
`docs/BACKLOG.md`, and files the initiation issues and the backlog issues. It writes no
`ARCHITECTURE.md`, `TECH-STACK.md`, `TEST-STRATEGY.md`, `AI-TOOL-GUIDE.md` or `README.md`, runs no `09-finalize`, and
makes no board call. Its `.cuevik/config.json` records `backlogModel` `flat`: the lane files **no
epic issues** (neither the initiation epic nor backlog epics) and instead gives each issue a native
GitHub issue type — `Task` for the `INIT-*` issues, `Feature` for the `PRD-*` issues — when the
repo's owner is an organisation that has those types (Issue types). Epics live only as logical rows
in `docs/BACKLOG.md`. The PRODUCT/PRD split is kept: two documents, two altitudes. Lean means fewer
sections, not looser rules: `_writing-rules.md` and every covered skill's rules apply to what is
written.

## Order

1. **Pitch** (§A).
2. **Auth, repo and checks** (§B). On Azure Repos (setup B), `00-bootstrap` §R's order replaces
   items 2–7, with the lane's branch and outputs.
3. **Runner §2.** The checks table, then the plan, then one approval (§C).
4. **Remote changes** (§D), with no further confirmation.
5. **Runner §3** — branch `init/express`.
6. **Outputs** (§E), in order: the bootstrap files, `PRODUCT.md`, `PRD.md`, `BACKLOG.md`. Each is
   shown and approved before its commit.
7. **PR** (§F).

## A. Pitch

Before anything else, offer once the optional one-paragraph pitch of `01-product-concept`
("Optional pitch"): ask it in chat as one plain sentence and accept "no" without comment. Keep the
answer; `01`'s part uses it and does not ask again.

## B. Auth, repo and checks

1. `00-bootstrap` §A (auth) and §B (repo), or on Azure Repos §T, §R.1 and §R.2. Repo creates are
   confirmed and run here, because every later check needs `<base>` on the code host.
2. Runner §1 checks 1 and 2 (clean tree, refresh `<base>`).
3. Every precondition of `00-bootstrap` §C (§R.3 on Azure Repos), with `init/express` added to
   §C.4: `codehost.sh pr list --head init/express --state open` prints nothing, or **STOP** — `An Express PR is already
   open: <url>. Merge it (then this lane is done), or close it and delete its branch (git push
   origin --delete init/express, git branch -D init/express), then re-run.`
4. Runner §1 check 6 for `docs/PRODUCT.md`, `docs/PRD.md` and `docs/BACKLOG.md`: any already on
   `<base>` is a **STOP** — the repo is past this lane; use the standard step or `cuevik-docs:update`.
5. The `superpowers` precondition of `01-product-concept` (runner §1 check 7).

## C. Plan and approval

Runner §2 as §8 describes. Rows of the checks table: the §B results. The plan table lists the
branch, the seven files (`CONTRIBUTING.md`, the two `.cuevik/` files, `.markdownlint.json` and the
three documents), and every remote change: `00-bootstrap` §E.3 (auto-delete head
branches) and §E.4 (the label and every initiation issue title); on Azure Repos §R.4 instead (the
work items, the pipeline and the `init-order` policy, created after the push as §R.6 says). Add one line: `08-backlog`'s
labels and backlog issues are listed for approval when that part starts. The plan also notes that
no epic issues are filed, that `backlogModel` is `flat`, and that the `INIT-*` issues are typed
`Task` and the `PRD-*` issues `Feature` when the owner supports issue types (Issue types). Ask
once: `Make these <N> changes on GitHub? For more details, review my Plan that I articulated
above.` (`Azure DevOps` in place of `GitHub` on Azure Repos) (`Yes, make all <N>` · `No, stop`).

## D. Remote changes

`00-bootstrap` §E.3 and §E.4 under its Express profile: no board (skip the Board, Fields, Efforts
and Sprint bullets — the lane has no board and asks about none) and no epic (skip the
`Epic: Project Initiation` issue and the sub-issue links). File one `INIT-*` story per step with
the `initiation` label and `@me`, and give each the `Task` issue type when the owner supports it
(see Issue types below). Report the story numbers. A failure **STOPS** and reports what was done;
a re-run reuses what exists (§E.4 reuses issues by exact title).

## E. Outputs

Create the branch (runner §3), then, in this order:

1. **Bootstrap files** (`00-bootstrap` §F):
   - `CONTRIBUTING.md` in new or insert mode as §F says, from `contributing-governance.md`, but with
     the `INITIATION-ONLY` block replaced by the Express block (that file, "Express variant").
   - `.cuevik/config.json`: the config schema's current `schemaVersion`, `origin` `initiated`,
     `boardState` `none`, `backlogModel` `flat`, and `initiation` from §D (its `stories` only, keyed by step slug as §F
     says — a `flat` repo has no `epic`). No `project`, no `missing`. It must satisfy the config
     schema.
   - `.cuevik/lineage.json`: the byte copy §F says, the full default lineage.
   - `.markdownlint.json`, unless §C.6 kept the repo's own.
   - The merge-order check: `.github/workflows/cuevik-init-order.yml` as §F says, or on Azure
     Repos `.azure-pipelines/cuevik-init-order.yml` (§R.5), whose config also carries `codeHost`.

   Commit with the `00-bootstrap` `commitMessage`.
2. **`01-product-concept`** under its Express profile, with the pitch from §A. Commit with its
   `commitMessage`.
3. **`02-product-requirements`** under its Express profile, reading `docs/PRODUCT.md` from the
   branch. Commit.
4. **`08-backlog`** under its Express profile: derive, approve, file the `PRD-*` stories (no epic;
   `Feature` type per Issue types), then write `docs/BACKLOG.md` with its Epics rows as logical
   groupings only (Issue column `—`). Commit.

Each commit is `git add <that step's outputs>` then `git commit` with that step's `commitMessage`
from `steps.yml`.

## F. PR

Runner §6 as §8 describes. Title: `docs: Express lane — governance, product concept, requirements
and backlog (express)`. Body, in order: the `express.yml` `prSummary`; **Architect** — the
`00-bootstrap` reviewer checklist; **Product Owner** — the `01`, `02` and `08` reviewer
checklists; **Express** — the block below; the lists the covered steps ask for (Deferred to the
Architect, Proposed PRODUCT.md changes, NFRs without targets), once; `Board: none, issues filed
only` (`Board: Azure Boards` on an Azure Boards tracker); the Issue types line (each type set, or `Issue types: not set (<reason>)`); `Closes
#<story>` for each step in `closes` (`Fixes AB#<story>` on Azure Boards, runner §6). On Azure
Repos: the `Governance` line of `00-bootstrap` §G, no `Fixes` line, and `--work-item <story>` for
each step in `closes`; after the push and before the PR, `00-bootstrap` §R.6 (pipeline on
`init/express`, the `init-order` policy), and after the PR, §R.7 on the lane's PR.

## Issue types

On an Azure Boards tracker (`00-bootstrap` §T) skip this section: work items are typed already
(`Task` for `INIT-*`, the story type for `PRD-*`), and the PR body says `Issue types: Azure Boards
work item types`.

Express files no epics and instead gives each issue a native GitHub issue type. Resolve
availability once, the first time issues are filed (bootstrap, §D), and reuse the result for the
backlog part. Types are additive: the labels (`initiation`; `story` + `priority:*`) are unchanged.

1. **Probe** the repo owner (`gh repo view <repo> --json owner --jq .owner.login`):
   `gh api orgs/<owner>/issue-types --jq '[.[] | select(.is_enabled) | .name]'`. `Task` and
   `Feature` both present → types are available.
2. **Available** → create each issue with its type: `gh issue create … --type Task` for an
   `INIT-*` issue, `--type Feature` for a `PRD-*` issue. A reused issue missing its type:
   `gh issue edit <n> --type <Task|Feature>`.
3. **Owner is an organisation but `Task`/`Feature` are missing** → ask once with `AskUserQuestion`:
   `This organisation has no Task/Feature issue types. Add them?` (`Yes, add them` · `No, file
   untyped`). This is an org-wide, persistent change, so the question is the approval.
   - `Yes` → create the missing ones
     (`gh api -X POST orgs/<owner>/issue-types -f name=Task -F is_enabled=true`, and the same for
     `Feature`), then type the issues as in step 2. A create that fails on scope or permission:
     say so and file untyped.
   - `No` → file untyped.
4. **Owner is a user, not an organisation** (the probe returns 404): issue types are an
   organisation-only feature and cannot be enabled on a personal account. Say so once and file
   untyped. Do not ask.
5. **Untyped** (declined or unavailable): file the issues with their labels only, and record in the
   PR body `Issue types: not set (<reason>); labels carry the data.`

## Reviewer checklist

The PR needs the approval of both roles (the lineage owners): the Architect for the governance
files, the Product Owner for the three documents. Apply the covered skills' checklists with their
Express profile changes. For `00-bootstrap`, the one change is its first line: `CONTRIBUTING.md`
holds the permanent layer verbatim (its `main` written as `<base>`, `00-bootstrap` §F) and the
Express variant of the initiation-only block (both
markers, the gate only, no ten-step table).

Express block:

- [ ] One branch, `init/express`, with four commits in the order bootstrap, PRODUCT, PRD, BACKLOG,
      each carrying the covered step's commit message.
- [ ] `.cuevik/config.json` has the config schema's current `schemaVersion`, `origin` `initiated`,
      `boardState` `none`, `backlogModel` `flat`, no `project` and no `missing`; `.cuevik/lineage.json` is
      byte-identical to the default lineage; `initiation` has `stories` only (no `epic`) and
      matches the `initiation`-labelled issues (one story per step `01`–`09`).
- [ ] No epic issue was filed (neither an initiation epic nor a backlog epic) and no sub-issue link
      was created. Epics appear only as logical rows in `docs/BACKLOG.md`, Issue column `—`.
- [ ] `INIT-*` issues carry the `Task` type and `PRD-*` issues the `Feature` type where the owner
      supports issue types; otherwise the PR body records `Issue types: not set (<reason>)`. On
      Azure Boards: `INIT-*` are `Task` work items and `PRD-*` the story type, tagged as above. The
      labels (`initiation`; `story` + `priority:*`) are unchanged.
- [ ] Every mandatory section of `PRODUCT.md` and `PRD.md` is filled. Every other heading is
      present, in template order, and holds only its Express stub line. No `[placeholder]` is left.
- [ ] `docs/ARCHITECTURE.md`, `docs/TECH-STACK.md`, `docs/TEST-STRATEGY.md`, `docs/AI-TOOL-GUIDE.md` and
      `README.md` are not
      in the diff, and nothing in the documents invents a decision those steps own.
- [ ] `CONTRIBUTING.md` has exactly one `INITIATION-ONLY` block, and it is the Express variant.
- [ ] The PR closes the stories of `01`, `02` and `08` (there is no epic to leave open).
- [ ] No board question was asked and no board call was made; the PR body says `Board: none,
      issues filed only`.
- [ ] On Azure Repos: `.cuevik/config.json` has the `codeHost` object, the diff has
      `.azure-pipelines/cuevik-init-order.yml` and no `.github/workflows/` file, the PR links the
      three stories as work items, and the `init-order` policy is on `<base>` or the PR body says
      `Governance: not enforced (<reason>)`.
