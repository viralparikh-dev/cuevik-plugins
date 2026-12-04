---
name: 00-bootstrap
description: Step 00 of cuevik-start. Run first, in the project folder. Connects or creates the repo on GitHub or Azure Repos, records where the stories live (GitHub issues or Azure Boards), optionally connects or creates a GitHub project board, files the initiation epic and stories (in Azure Boards, or as GitHub issues on the board when there is one), and sets up the init-order check that enforces initiation merge order (on GitHub auto-delete head branches, a ruleset and an Actions workflow; on Azure Repos a pipeline and a required build-validation policy). Its PR adds the CONTRIBUTING.md governance layer, .cuevik/config.json, .cuevik/lineage.json, .markdownlint.json and the merge-order check file.
disable-model-invocation: true
---

# 00-bootstrap

Load these in order and run them as one workflow:

1. `${CLAUDE_PLUGIN_ROOT}/references/runner.md` — the workflow.
2. The `00-bootstrap` entry in `${CLAUDE_PLUGIN_ROOT}/references/steps.yml` — branch, outputs,
   commit message, PR summary, special preconditions and actions.
3. This file — what is specific to bootstrap.
4. `${CLAUDE_PLUGIN_ROOT}/references/contracts/board/board.md`, then
   `${CLAUDE_PLUGIN_ROOT}/references/board-adapter.md` — every board operation (`board.read`,
   `board.create`, …) and how its result is classified: the core holds the operations shared
   with cuevik-ship, the adapter the rest. This file holds the questions and calls the operations
   by name.
5. `${CLAUDE_PLUGIN_ROOT}/references/contracts/tracker/tracker.md` — the work-item operations, when
   the stories live in Azure Boards (§T).
6. `${CLAUDE_PLUGIN_ROOT}/references/contracts/codehost/codehost.md` — the repo, pull-request,
   pipeline and policy operations, when the code lives on Azure Repos (§R).
7. `${CLAUDE_PLUGIN_ROOT}/references/contracts/branching/branching.md` — `<base>`, the repo's
   default branch. A new or empty repo has none until §B.4 pushes its first branch.

If any file fails to load, stop and output: `Error: <file> could not be loaded. Resolve this
before running 00-bootstrap.` On conflict, precedence is runner > `steps.yml` > this file, except
where the runner defers to this file (runner §0 and §1 for `bootstrap: true`). The adapter owns the
board commands and results.

Owner and reviewers come from the `CONTRIBUTING.md` entry of
`${CLAUDE_PLUGIN_ROOT}/references/contracts/lineage/lineage.example.json` (runner Inputs §3).

The code lives on GitHub, setup A (stories in GitHub issues) or setup C (stories in Azure Boards,
§T), or on Azure Repos, setup B (stories in Azure Boards; §R replaces the GitHub parts). Run every
`gh`, `tracker.sh` and `codehost.sh` command through the Bash tool; `tracker.sh` stands for
`bash "${CLAUDE_PLUGIN_ROOT}/references/contracts/tracker/tracker.sh"` and `codehost.sh` for
`bash "${CLAUDE_PLUGIN_ROOT}/references/contracts/codehost/codehost.sh"`. With an Azure Boards
tracker every call of either sets `CUEVIK_CONFIG=<draft>` (§T.3). Ask one question at a time and never
use a value the operator has not given or confirmed. Every question and confirmation goes through
`AskUserQuestion` (runner, Asking The Operator); the `(Recommended)` options here are `private`
(§B.3) and the Cuevik template (§D.6).

## Order

**Where the code lives.** First: an `origin` on `dev.azure.com` or `*.visualstudio.com`, or the
operator's answer to `Where will the code live?` (`GitHub (Recommended)` · `Azure Repos`) when
there is no `origin` (confirm `init`'s answer instead of asking again). An `origin` on `github.com`
is GitHub. Azure Repos: follow §R's order instead of the list below.

Bootstrap runs before the folder is necessarily a repo, so its order differs from other steps:

1. **Auth** (§A).
2. **Repo** (§B). Repo creates are confirmed and run here, because every later check needs `<base>`
   on GitHub.
3. **Tracker** (§T): where the stories live.
4. **Runner §1 checks 1, 2 and 7** — check 7 is the `steps.yml` special precondition plus §C.
5. **Board** (§D). Optional. Questions and reads only. None on Azure Boards.
6. **Runner §2.** Show the checks table, then the plan: every §E change that applies, with its
   commands. Ask once: `Make these <N> changes on GitHub? For more details, review my Plan that I
   articulated above.` (`Yes, make all <N>` · `No, stop`).
7. **Remote changes** (§E), in order, with no further confirmation. §E.5 (board workflows) then
   needs the operator in GitHub, so it guides and asks.
8. **Runner §3** — branch `init/bootstrap`.
9. **Outputs** (§F). Show the files and wait for approval before committing.
10. **Runner §5–§6** — commit, push on approval, PR (§G).

## A. Auth

1. `gh auth status`. Non-zero: **STOP** — `gh is not signed in. Run gh auth login, then re-run.`
2. The Projects probe runs in §D once the board owner is known, and the admin check in §C once the
   repo is known. Do not rely on the `X-OAuth-Scopes` header: fine-grained tokens do not send it.

## B. Repo

Detect the folder's state with:

- `git rev-parse --show-prefix` — non-zero: not a repo. Non-empty output: the folder is a
  subfolder of another repo — **STOP** — `This folder is inside the git repo at <git rev-parse
  --show-toplevel>. Run 00-bootstrap from the project repo's root, or, if that parent repo is not
  your project, move this folder out of it (or remove the stray .git there), then re-run.` Never
  delete a `.git` folder yourself. (Do not compare `--show-toplevel` with the current path: on
  Windows the two use different path forms.)
- `git remote get-url origin` — the remote, if any.
- `ls -A` — empty output: empty folder.

| State | Action |
| --- | --- |
| Repo, `origin` on `github.com` | `gh repo view --json nameWithOwner,isEmpty`. Ask the operator to confirm it is the project repo. `isEmpty` true: B.4. |
| Repo, `origin` on `github.com`, `gh repo view` fails | **STOP** — `origin points at <url>, which does not exist or you cannot access. Fix or remove origin, then re-run.` |
| Repo, `origin` not on `github.com` | **STOP** — GitHub only. |
| Repo, no `origin` | Ask owner and name (B.1). Existing: connect it (B.2). Missing: create it (B.3). |
| Not a repo, empty folder | Ask owner and name (B.1). Existing: confirm, then `gh repo clone <owner>/<name> .` (an empty repo then needs B.4). Missing: create it (B.3), which starts with `git init -b main`. |
| Not a repo, folder has files | **STOP** — `This folder has files but is not a git repo. Commit them to a repo yourself, then re-run.` Never commit the operator's files. |

**B.1 Owner and name.** Offer the signed-in user (`gh api user --jq .login`) and their
organisations (`gh api user/orgs --jq '.[].login'`) as owners. Then `gh repo view <owner>/<name>`:
exit 0 means the repo exists.

**B.2 Connect an existing repo.** Confirm, then `git remote add origin
https://github.com/<owner>/<name>.git` and `git fetch origin`.

- The remote has commits: look up `<base>` (branching.md), its default branch. An existing repo
  keeps it.
- The remote has commits, the local repo has none: `git checkout -B <base> origin/<base>`.
- Both have commits: `git merge-base --is-ancestor <base> origin/<base>` must exit 0. Otherwise
  **STOP** — local `<base>` has commits GitHub does not; the operator reconciles them.
- The remote is empty: go to B.4.

**B.3 Create a missing repo.** In this order:

1. Ask the visibility (`private` or `public`; suggest `private`).
2. Show every command below that applies as one list and wait for one `yes`:
   - `git init -b main` (folder is not a repo yet);
   - the B.4 empty commit (the current branch has no commit yet);
   - `gh repo create <owner>/<name> --<visibility> --source . --remote origin --push`.
3. Run them in that order. The current branch (`git branch --show-current`) is the one pushed and
   becomes the new repo's default branch: name it in the list of item 2. No current branch (a
   detached HEAD): **STOP**.

**B.4 First branch on GitHub.** The GitHub repo is new (B.3) or empty (`isEmpty` true), so a branch
must be pushed before anything else; it becomes the default branch, `<base>`. It is the current
branch when that has commits, else `main`.

- Local `<base>` has no commit (`git rev-parse --verify -q <base>` non-zero): run
  `git commit --allow-empty -m "chore: initialize repository"` on `<base>`. This is the only commit
  bootstrap makes on `<base>`; it holds no files. Use exactly that message: no body, no
  `Co-Authored-By` or other trailer, whatever the session's own commit attribution says.
- Push `<base>`: B.3's `--push`, or `git push -u origin <base>`.

Confirm the commit and push with the create or connect that needs them.

Report what was created or connected before going on.

## T. Tracker

1. Ask `Where will this project's user stories live?` (`GitHub issues (Recommended)` · `Azure
   DevOps Boards`). When `init` already asked, confirm its answer instead (`Yes` · `No, stop`).
2. **GitHub issues:** nothing more; skip the rest of §T. **Azure DevOps Boards:** ask the
   organisation and project as `adopt` §C.1 does (open questions; a new project has no Azure Repos
   values to offer), then the process names as `adopt` §C.2 does. Ask for no sample story.
3. **Draft.** Write `{"tracker": {…}}` — `kind` `azure-devops`, `organization`, `project`, and only
   the names that differ from the defaults (config contract) — to the file
   `git rev-parse --git-path cuevik-bootstrap-config.json` prints. It is inside `.git`, so the
   working tree stays clean for runner §1 check 1. Every `tracker.sh` call in this step sets
   `CUEVIK_CONFIG` to it; §F copies the `tracker` object from it.
4. **Access.** `tracker.sh auth`, then `tracker.sh query --limit 1`. Either non-zero: **STOP** with
   what the script said (sign-in, the extension, or an organisation or project that cannot be
   read).

Organisation and project names are the operator's answers and go only into the project's
`.cuevik/config.json`.

## C. Bootstrap preconditions (runner §1 check 7)

Run after runner §1 checks 1 and 2. Repo = `<owner>/<name>` from §B.

1. Look up `<base>` (branching.md): the repo's default branch. The runner and every step use it.
2. `gh repo view <repo> --json viewerPermission --jq .viewerPermission` is `ADMIN`, or **STOP**:
   bootstrap changes a repo setting, and links a board when there is one.
3. `git show <base>:.cuevik/config.json` and `git show <base>:.cuevik/lineage.json` both non-zero, or
   **STOP**: `This repo is already bootstrapped.` Add or change the board through a PR that edits
   `.cuevik/config.json` (the config contract README, "Adding or repairing a board").
4. `gh pr list --head init/bootstrap --state open --json url` returns `[]`, or **STOP** —
   `A 00-bootstrap PR is already open: <url>. Merge it (then this step is done), or close it and
   delete its branch (git push origin --delete init/bootstrap, git branch -D init/bootstrap),
   then re-run.`
5. `git show <base>:CONTRIBUTING.md`:
   - Non-zero: **new** mode — write the whole file.
   - Contains `<!-- BEGIN INITIATION-ONLY -->`: **STOP** — the governance layer is already there.
   - Otherwise: **insert** mode (§F).
6. `git show <base>:.markdownlint.json` exit 0: keep the repo's file. Do not write or commit it, and
   say so in the PR.
7. GitHub issues tracker only: `gh repo view <repo> --json hasIssuesEnabled --jq .hasIssuesEnabled`
   is `true`, or **STOP**: bootstrap files the initiation issues (§E.4). Turn on Issues in the repo
   settings, then re-run. (Azure Boards: §T.4 checked access.)

## D. Board (questions and reads only)

**Azure Boards tracker (§T):** skip this section. Azure Boards is the project's board, so there is
nothing to pick, link or create: the state is `none`, without a question. §E.1, §E.2, §E.5 and the
board lines of §E.4 are skipped too, and the PR body says why (§G).

The board is optional. Every board call is an operation in
`${CLAUDE_PLUGIN_ROOT}/references/board-adapter.md` (the adapter) or in the board core it builds on;
this section holds the questions. A board result never stops bootstrap: `unavailable`, or the
operator choosing `No board`, ends the board work with state `none` (§F), and a `degraded` result
becomes a `missing` part.

1. **Owner.** Ask: `Use <repo owner> as the board owner? (yes, or name another user or
   organisation)`. A board can belong to a different owner than the repo.
2. **Projects probe.** `board.read` `probe`. `unavailable`: say why, in the adapter's words, and
   that bootstrap goes on without a board. The state is `none`: skip the rest of §D, §E.1, §E.2,
   §E.5 and the board lines of §E.4. A cloud session ends up here, because it cannot reach Projects.
3. **Pick, create or skip.** `board.read` `list`. Ask `Which board should track this project?` with
   up to two of the most likely open boards (labelled `#<number> <title>`), `Create a new board`
   (suggest the repo name as title) and `No board`. List every open board in the chat block above
   the question; any other number comes through `Other`.
   - `No board`: the operator's choice, not a failure. The state is `none`: skip as in step 2, and
     do not report it as a problem.
   - A new board: resolve the template first (D.6).
4. **Already linked?** For an existing board, `board.read` `linked`.
5. **Status field.** For an existing board, `board.read` `status` now; for a new one, after it is
   created (§E). `unavailable` (no single-select field named `Status`): say so and ask step 3
   again, so the operator can pick another board or `No board`.
6. **Template** (new board only). Read the Cuevik template's `owner`, `number`, `title` and `url`
   from `${CLAUDE_PLUGIN_ROOT}/references/board-template.json`; never write them from memory. Ask
   `How should the new board start?` with these options, in this order:

   | Label | Description |
   | --- | --- |
   | `Cuevik template (Recommended)` | `Copies <title>: fields, views and workflows ready to use.` |
   | `Your template` | `Copies a board you choose; you pick or paste its link next.` |
   | `Blank board` | `An empty board with only Todo, In Progress and Done.` |

   - **Your template:** ask in plain chat, not with `AskUserQuestion` (runner, Asking The
     Operator, typed values): `Paste the link to your template board.` Offer no options or list;
     the operator's next message is the answer. Accept
     `https://github.com/users/<owner>/projects/<number>`, the `orgs/` form, or `<owner>/<number>`.
     Anything else: say what form is expected and ask again.
   - **Check** the chosen template can be read: `board.read` `template`. Exit 0: the new board is a
     copy of it (§E.1), with its fields, views and workflows. `unavailable`: say so and why, then
     ask the first question again.
   - **Blank board:** confirm with `Yes` / `No` that a board with only GitHub's default Status
     options and no custom fields or views is wanted. Never pick for the operator.

## E. Remote changes

List every change below that applies in the runner §2 plan, with its exact command. Run them,
once approved there, in this order. A board operation (the adapter) never stops bootstrap: note
its result for §F and the PR body (`degraded` with its part, or `unavailable`) and go on. Any other
failure **STOPS**.

1. **Create the board** (if chosen): `board.create`, then `board.read` `status` on the new board
   (D.5). `unavailable`: report why. The state is `none`: skip §E.2, §E.5 and the board lines of
   §E.4.
2. **Link the board** (unless already linked): `board.link`. `degraded` (part `link`): show the
   error and go on.
3. **Auto-delete head branches** (unless
   `gh repo view <repo> --json deleteBranchOnMerge --jq .deleteBranchOnMerge` is already `true`):
   `gh repo edit <repo> --delete-branch-on-merge`.
4. **Initiation issues.** They show initiation's progress, on the board when there is one: one
   epic, plus one story per step in `steps.yml` without `bootstrap: true`, in order (this step has
   none: it runs before the issues exist). They carry only the `initiation` label, never `epic` or
   `story`, which belong to the real backlog. This is one change in the §2 plan; list every title
   there. The issues are filed whatever the board state.
   - Label, unless `gh label list --search initiation --json name --jq '.[].name'` prints
     `initiation`: `gh label create initiation --color 0E8A16 --description "cuevik-start initiation tracking"`.
   - Existing: `gh issue list --label initiation --state all --limit 100 --json number,title,state,url`.
     Reuse an open issue whose title matches exactly; create only the missing ones. A matching
     issue that is closed: say so and ask whether to reopen it (`gh issue reopen <n>`) or stop.
   - Epic, title `Epic: Project Initiation`:
     `gh issue create --label initiation --assignee @me --title "Epic: Project Initiation" --body "<body>"`. Body: `Tracks
     project initiation with /cuevik-start. Each sub-issue closes when its step's PR merges into
     <base>; the last step's PR closes this epic.` It prints the issue URL; the number is its last
     path segment.
   - One story per step, title `INIT-<NN>: <title>` (`<NN>` is the id's two-digit prefix,
     `<title>` the step's `title`), e.g. `INIT-01: Product Concept`. Body: `Run
     /cuevik-start:<id> in a new session. Writes <primary output>. Closes when the <branch> PR
     merges into <base>.` Create it the same way, with `--assignee @me`.
   - Assignee: every initiation issue is assigned to the signed-in user who runs bootstrap
     (`@me`). A reused issue without that assignee: `gh issue edit <n> --add-assignee @me`.
   - Sub-issues: link each story to the epic, unless
     `gh api repos/<repo>/issues/<epic>/sub_issues --jq '.[].number'` already lists it:
     `gh api -X POST repos/<repo>/issues/<epic>/sub_issues -F sub_issue_id=<id>`, where `<id>` is
     `gh api repos/<repo>/issues/<story> --jq .id` (the REST id, not the number).
   - Board (only when a board is recorded): `board.addItem` for the epic and each story. Do not set
     Status. `degraded`: part `items`.
   - Fields (same condition): `board.setField` for these values. `Priority` and `Size` on each
     story's item from the step's `storyPriority` and `storySize` in `steps.yml`, and `Priority`
     `High` on the epic. `Item Type` `Epic` on the epic and `Story` on each story (a custom field:
     GitHub reserves the name `Type` for organisation Issue Types). A board without the field, or
     without that option: skip it and say so in the PR body. Never create fields or options. A set
     that fails on a field the board has: part `fields`.
   - Efforts: `board.setField` the `Efforts` number field on each story's item to the step's
     `storyEfforts` (hours). Leave the epic's empty: the board sums its stories. No `Efforts`
     field: skip, as above.
   - Sprint: `board.sprint`, then the epic and every story go
     in `Sprint-00` when it was created. No `Sprint` iteration field: skip and say so in the PR
     body.

   **On Azure Boards (§T)** the same epic and stories are work items, filed through `tracker.sh`
   (with `CUEVIK_CONFIG`, §T.3) instead of `gh`:
   - No label to create: `initiation` is a tag.
   - Existing: `tracker.sh query --tag initiation --state all`, then `tracker.sh view <id>` for
     each. Reuse an open item whose title matches exactly; create only the missing ones. A matching
     item that is closed: say so and **STOP** — reopen it in Azure Boards, then re-run.
   - Epic: `tracker.sh create --type epic --label initiation --title "Epic: Project Initiation"
     --body-file <f>`, with the body above. It prints the item's URL; the id is its last segment.
   - Each story: `tracker.sh create --type Task --label initiation --title "INIT-<NN>: <title>"
     --body-file <f>`, with the body above. `Task`, not the story type: `init` and
     `/cuevik-ship:ready` count stories by type, and initiation items are not backlog.
   - Parent: `tracker.sh link <story> --parent <epic>`, unless `tracker.sh parent <story>`
     already prints the epic.
   - Assignee: not set (the tracker contract has no assignee); the PR body says so.
   - Board, Fields, Efforts and Sprint: skipped, as there is no board (§D).

   Report the epic and story numbers; §F writes them to `.cuevik/config.json`.
5. **Board workflows** (only when a board is recorded): `board.workflows`. All seven are required
   on a board created in §E.1; on an existing board only `Item closed`. Its result `degraded`
   (part `workflows`) when the operator picks `Skip workflows`; `Stop bootstrap` is the operator's
   own choice, so **STOP** and report what is on and what is not.
6. **Branch ruleset on `<base>`.** Create the ruleset that enforces initiation merge order, unless it
   already exists. First read the repo's rulesets:
   `gh api repos/<repo>/rulesets --jq '.[] | select(.name=="cuevik-init-main") | .id'`.
   - A line is returned: the ruleset is already there. Skip the create and say so in the PR body.
   - Empty: create it from the plugin's payload (never copied into the repo):
     `gh api repos/<repo>/rulesets --input ${CLAUDE_PLUGIN_ROOT}/references/ruleset-main.json`.

   The payload protects `<base>`: a pull request is required (0 required approvals, so the solo author
   can still merge), the `init-order` status check is required with strict (up-to-date) policy, and
   direct push, deletion and force-push are blocked, with no bypass actors. That required check is
   reported by `.github/workflows/cuevik-init-order.yml`, which this step commits (§F); a required
   check that has not reported yet correctly leaves a PR waiting. This is not a board operation, so
   a failed `gh api` create **STOPS** bootstrap (below). GitHub Actions must be enabled for the
   check to report; it is on by default for new repos.

Report each result. If a change that is not a board operation fails, **STOP** and report what was
done and what was not. A re-run finds the board in the list, sees the link, skips the setting,
reuses the `initiation` issues by title and finds the `cuevik-init-main` ruleset already present,
so nothing is created twice.

## F. Outputs (on `init/bootstrap`)

Write exactly these files (`steps.yml` `outputs`), nothing else:

- **`CONTRIBUTING.md`** — from `${CLAUDE_PLUGIN_ROOT}/references/contributing-governance.md`, the
  text between `<!-- BEGIN CONTENT -->` and `<!-- END CONTENT -->`, verbatim but for the one
  substitution that file names: each `main` in backticks is written as `<base>`.
  - New mode: that text is the whole file.
  - Insert mode: keep the existing file verbatim. Insert the text, without its `# Contributing`
    line, after the existing file's first `#` heading line (at the top if it has none). Show the
    diff and wait for approval.
- **`.cuevik/config.json`** — from the values read in §D and §E, never typed or guessed:

  ```json
  {
    "schemaVersion": <the config schema's current schemaVersion>,
    "origin": "initiated",
    "boardState": "<configured | partial | none>",
    "backlogModel": "epic-grouped",
    "missing": ["<link | items | fields | workflows>"],
    "project": {
      "owner": "<board-owner>",
      "number": <number>,
      "id": "<board.read id>",
      "statusField": {
        "id": "<Status field id from §D.5>",
        "options": { "<option name>": "<option id>" }
      }
    },
    "initiation": {
      "epic": <epic number from §E.4>,
      "stories": { "<step slug>": <story number from §E.4> }
    }
  }
  ```

  `boardState` comes from the board results of §D and §E, never from a guess:
  - no board recorded (`No board`, the probe or `board.create` `unavailable`, or no usable
    `Status` field): `none`. Write neither `project` nor `missing`.
  - a board recorded and no `degraded` result: `configured`. Write `project`, not `missing`.
  - a board recorded and at least one `degraded` result: `partial`. Write `project`, and `missing`
    with each degraded part once (`link`, `items`, `fields`, `workflows`).

  `origin` is `initiated`: this repo runs the initiation steps (`adopt` writes `adopted`). With an
  Azure Boards tracker (§T), add the `tracker` object from the §T.3 draft, as it is; with GitHub
  issues, no `tracker` key. No `codeHost` key when the code is on GitHub (on Azure Repos, §R.5). Once the config is committed,
  delete the draft (`rm "$(git rev-parse --git-path cuevik-bootstrap-config.json)"`).

  `backlogModel` is `epic-grouped` in the standard lane: `00-bootstrap` files the initiation epic
  (§E.4) and `08-backlog` the backlog epics. The Express lane writes `flat` and files no epic (its
  Express profile).

  `options` holds every option from §D.5, as read. `stories` has one entry per story from §E.4,
  keyed by the step's `slug` in `steps.yml` (`product-concept`), never by its numbered id.
  `initiation` is always written: the issues are filed whatever the state. No `$schema` key. It must
  satisfy `${CLAUDE_PLUGIN_ROOT}/references/contracts/config/config.schema.json`: re-read the file
  and check each rule there before committing.
- **`.cuevik/lineage.json`** — a byte-for-byte copy of
  `${CLAUDE_PLUGIN_ROOT}/references/contracts/lineage/lineage.example.json` (copy the file; do not
  retype it).
- **`.markdownlint.json`** — unless §C.6 kept the repo's own:

  ```json
  {
    "default": true,
    "MD013": false,
    "MD024": { "siblings_only": true }
  }
  ```

- **`.github/workflows/cuevik-init-order.yml`** — a byte-for-byte copy of
  `${CLAUDE_PLUGIN_ROOT}/references/workflows/cuevik-init-order.yml` (copy the file; do not retype
  it). It is the `init-order` status check the §E.6 ruleset requires: on each step's `init/<slug>`
  PR it fails until the previous step's PR has merged into `<base>`.

Do not add stack-specific commands to `CONTRIBUTING.md`; `04-tech-stack` appends them. Never copy
the runner, `steps.yml`, templates, roles or contracts into the repo.

## R. Azure Repos (setup B)

The code lives on Azure Repos and the stories in Azure Boards: GitHub issues with Azure Repos is
not supported, so §T.1 is a confirmation (`Azure DevOps Boards` · `No, stop`). §R replaces the
GitHub parts of this step — §A, §B, §C.1, §C.2, §C.4, §C.7, §D, §E.1–§E.3, §E.5 and §E.6 — and
changes §F and §G as it says. §C.3, §C.5, §C.6 and the Azure variant of §E.4 apply as written.
There is no board (§D): `boardState` is `none`. Every `codehost.sh` call sets `CUEVIK_CONFIG` to the
§T.3 draft, which §R.2 extends with a `codeHost` object.

**Order.** 1. §T. 2. §R.1 auth. 3. §R.2 repo (creates confirmed and run here). 4. Runner §1 checks
1, 2 and 7 (§R.3). 5. Runner §2: the checks, then the plan (§R.4) and its one approval, asked as
`Make these <N> changes on Azure DevOps? For more details, review my Plan that I articulated
above.` 6. §E.4 (Azure Boards variant). 7. Runner §3, branch `init/bootstrap`. 8. §F (§R.5). 9.
Runner §5 and the push of runner §6.1. 10. §R.6 governance. 11. The PR (runner §6, §G). 12. §R.7,
the first `init-order` run.

**R.1 Auth.** `codehost.sh auth` with the draft. Non-zero: **STOP** with what it said (`az login`,
or the `azure-devops` extension). `az login` does not sign `git` in: §R.2 checks git access
separately.

**R.2 Repo.** Organisation and project are §T's, unless the operator says the repo lives in another
project of the same organisation (ask: `Is the repo in <project> too?`, `Yes (Recommended)` · `No,
another project`). The repo name: from an Azure Repos `origin` (adopt §A.2's table reads
organisation, project and name from it; confirm them), else ask, suggesting the folder's name. Add
`"codeHost": {"kind": "azure-devops", "organization": …, "project": …, "repository": …}` to the
draft, then `codehost.sh repo view`:

| Folder and repo | Action |
| --- | --- |
| Folder has files but is not a repo | **STOP** as §B says. |
| `origin` set, not Azure Repos | **STOP** — `origin is <url>; this project's code lives on Azure Repos. Fix or remove origin, then re-run.` |
| `exists` false | Create it: confirm, as one list, `git init -b main` (not a repo yet), `codehost.sh repo create` (prints the git URL), `git remote add origin <url>`, the §B.4 empty commit and `git push -u origin <base>`. Needs *Create repository* on the project (Contributors lack it by default: say so on a refusal and **STOP**). |
| `exists`, `empty` | Connect it (`git remote add origin <url>`, unless `origin` is already it), then the §B.4 empty commit and `git push -u origin <base>`, confirmed as one list. Folder not a repo: `git init -b main` first. |
| `exists`, not `empty` | Connect it and `git fetch origin`, with §B.2's rules for local and remote commits. |

Before the first `git push` or `git fetch`: `git ls-remote origin`. Non-zero: **STOP** — `git
cannot reach <url>. az login does not sign git in: use Git Credential Manager (it comes with Git
for Windows; on macOS or Linux install it, or give a personal access token with Code (Read & write)
as the password when git asks), then re-run.` A repo that was not `empty` keeps its default branch:
`<base>`. One this step created or found `empty`: after the push, `codehost.sh repo view` again;
`defaultBranch` must be the `<base>` just pushed. Otherwise run `codehost.sh repo default-branch
<base>`; a refusal (it needs *Edit policies*) does not stop bootstrap: every PR names `<base>` as its
target (set `CUEVIK_BASE=<base>` on the later script calls of this step), and the PR body records
`Default branch: not <base> (<reason>); a project administrator runs: az repos update --repository
<repo> --default-branch <base> --org <org> --project <project>`.

**R.3 Preconditions** (runner §1 check 7), in place of §C.1, §C.2, §C.4 and §C.7:

1. `codehost.sh pr list --head init/bootstrap --state open` prints nothing, or **STOP** with §C.4's
   message and its `git push origin --delete` and `git branch -D` commands.
2. No administrator check: §R.6 tries each governance change and degrades on a refusal.
3. §C.3, §C.5 and §C.6 as written; §T.4 checked the tracker.

**R.4 Plan.** The §E.4 work items (every title), then the governance changes of §R.6 with their
commands: the pipeline and the required `init-order` build-validation policy on `<base>`. No
auto-delete setting (Azure Repos has none): every PR is created with `--delete-branch` instead.
Say that the policy needs *Edit policies* and that bootstrap degrades without it (§R.6).

**R.5 Outputs.** §F as written, with two changes:

- `.cuevik/config.json` also gets the `codeHost` object from the draft, as it is, after `tracker`.
- `.azure-pipelines/cuevik-init-order.yml`, a byte-for-byte copy of
  `${CLAUDE_PLUGIN_ROOT}/references/pipelines/cuevik-init-order.yml`, in place of
  `.github/workflows/cuevik-init-order.yml` (which is not written). It is the `init-order` check
  the §R.6 policy requires: the GitHub workflow's step table and rule, run by Azure Pipelines.

**R.6 Governance** (after the push, so the pipeline's file is on Azure Repos):

1. `codehost.sh pipeline create --name cuevik-init-order --yml-path
   .azure-pipelines/cuevik-init-order.yml --branch init/bootstrap` prints the pipeline's id (a
   re-run reuses it by name). Contributors can create pipelines.
2. `codehost.sh policy add-build --name init-order --pipeline-id <id> --branch <base>` adds the
   required policy (a re-run reuses it by name). It is blocking, queued on every PR update, and
   its build goes stale as soon as `<base>` is updated: the GitHub ruleset's strict policy. Any
   required policy also blocks direct pushes to `<base>` and its deletion, as the ruleset does.

Either call failing does not stop bootstrap. Record `Governance: not enforced (<the first line of
the error>)` for the PR body, with the commands an administrator runs to finish it: the failed
`codehost.sh` call written as its `az pipelines create` or `az repos policy build create` command
(`codehost.md`), with this project's values. The local gate (runner §1 check 4) still stops a step
from starting out of order.

**R.7 The first run.** After the PR is open, its own `init-order` run tells whether an agent can
run the pipeline (`init/bootstrap` has no predecessor, so the run passes whenever it runs). Read
`codehost.sh pr checks <n>` every 20 seconds for up to 5 minutes, until the `init-order` line is
`approved`, `rejected` or `broken`:

- `approved`: the gate is enforced; say so.
- `rejected` or `broken`: the pipeline cannot run, most often because the organisation has no
  hosted parallel job (a new organisation must request the free grant, or use a self-hosted
  agent). A required check that cannot run blocks every PR, so remove the policy now,
  `codehost.sh policy remove-build --name init-order --branch <base>`, and tell the operator:
  `Governance: not enforced (the init-order pipeline could not run). Once the organisation has a
  parallel job, an administrator runs: <the az repos policy build create command>`. Say which
  build to open for the reason.
- Still `queued` or `running` after 5 minutes: say so, with the PR's link; the PR waits for the
  run, and if no agent ever picks it up, remove the policy as above.

## Express profile

`/cuevik-start:express` drives §A, §B, §C, §E.3, §E.4, §E.6 and §F. It skips §D, §E.1, §E.2 and
§E.5 and the board bullets of §E.4: the lane has no board, so `boardState` is `none` without a
question; on an Azure Boards tracker it still asks §T. On Azure Repos it follows §R, with the
lane's branch `init/express` in place of `init/bootstrap` (§R.3's open-PR check, the §R.6
pipeline's `--branch`, and §R.7 on the lane's PR), and writes the §R.5 pipeline file in place of the
workflow. It still sets up the §E.6 ruleset and writes the §F workflow: the lane's own `init/express`
PR is not a step's branch, so the `init-order` check passes it ungated, and the ruleset then
governs any standard step that graduates the repo later (`03-architecture` onward). It
also files **no epic**: skip the `Epic: Project Initiation` issue and the sub-issue links of §E.4,
and file only the `INIT-*` stories, each given the `Task` issue type when the owner supports it
(the lane's Issue types procedure in `skills/express/SKILL.md`). On Azure Boards they are `Task`
work items, as §E.4 says, with no parent link. In §F it writes `CONTRIBUTING.md`
with the Express variant of the initiation-only block (`contributing-governance.md`, "Express
variant") and `.cuevik/config.json` with `boardState` `none`, `backlogModel` `flat`, and
`initiation` holding `stories` only (no `epic`). The branch, the commit and the PR (§G) belong to
the lane, not to this step. The reviewer checklist applies with two changes: its first line accepts
the Express variant of the block, and no epic or sub-issue link is expected.

## G. PR

Follow runner §5–§6. The PR body covers the `prSummary`:

- Repo: connected or created (owner, name, visibility; on Azure Repos the organisation, project
  and name), any first commit from B.4, and on Azure Repos the default branch (§R.2).
- Tracker: GitHub issues, or Azure Boards with the organisation and project (§T), and any process
  names that differ from the stock Agile ones.
- Board: the `boardState` recorded. With an Azure Boards tracker: `none — Azure Boards is the
  board`, and no other board line. For `configured` or `partial`: owner, number, URL; existing,
  copied from the template (with any differences), or blank; linked now or already linked. For
  `partial`: each `missing` part and why. For `none`: why (the operator chose no board, or the
  adapter's reason). `none` and `partial` end with: `Add or repair the board through a PR on
  .cuevik/config.json (config contract README, "Adding or repairing a board"). 08 and status remind
  you.`
- Repo settings changed: auto-delete head branches (GitHub). On Azure Repos: none; each PR deletes
  its source branch when it completes.
- Initiation issues: the epic and each story, by number (`AB#<n>` on Azure Boards), created now or
  reused; assignee (on Azure Boards: not set). With a
  board: the Item Type, Priority, Size and Efforts set, and Sprint-00 created and used (or each
  skipped, with why).
- Board workflows (with a board): which of the seven (§E.5) are on, and that `Auto-add to project`
  filters this repo with `is:issue,pr is:open label:bug`.
- `CONTRIBUTING.md` new or insert mode; `.markdownlint.json` written or kept.
- Branch ruleset `cuevik-init-main` created on `<base>` (or already present), and the
  `.github/workflows/cuevik-init-order.yml` merge-order check it requires. Note that GitHub Actions
  must be enabled for the `init-order` check to report. On Azure Repos instead: the
  `cuevik-init-order` pipeline and the required `init-order` build-validation policy on `<base>`
  (§R.6), or `Governance: not enforced (<reason>)` with the administrator's commands, and the
  `.azure-pipelines/cuevik-init-order.yml` file.
- The reviewer checklist below, and the self-review gate from `CONTRIBUTING.md`.

## Reviewer checklist

- [ ] `CONTRIBUTING.md` holds the governance layer verbatim (its `main` written as `<base>`), with
      both `INITIATION-ONLY` markers. In insert mode, the existing text is unchanged.
- [ ] No stack-specific commands in `CONTRIBUTING.md`.
- [ ] `.cuevik/config.json` has the config schema's current `schemaVersion`, `origin`
      `initiated`, `backlogModel` `epic-grouped`, and a `boardState` that matches what happened: `none` has neither `project`
      nor `missing`; `configured` has `project` and no `missing`; `partial` has `project` and a
      non-empty `missing`. The PR body says why for `none` and `partial`.
- [ ] With a board recorded, `project` names the board that is linked to this repo (unless
      `missing` lists `link`), and its ids were read from GitHub.
- [ ] `.cuevik/lineage.json` matches the plugin's default lineage.
- [ ] `.cuevik/config.json` `initiation` matches the `initiation`-labelled issues: the epic and one
      story per step after 00, keyed by step slug, each a sub-issue of the epic, and on the board
      when there is one (unless `missing` lists `items`). No `epic` or `story` label on any of them.
      On Azure Boards: an Epic and one `Task` per step, each tagged `initiation` and a child of the
      Epic; `tracker` in the config names that organisation and project.
- [ ] GitHub: `gh repo view --json deleteBranchOnMerge` returns `true`.
- [ ] No organisation, project or person's name from Azure DevOps appears outside
      `.cuevik/config.json`.
- [ ] `.github/workflows/cuevik-init-order.yml` matches the plugin's workflow byte for byte. On
      Azure Repos: `.azure-pipelines/cuevik-init-order.yml` matches the plugin's pipeline byte for
      byte, there is no `.github/workflows/` file, and `.cuevik/config.json` has a `codeHost` object
      naming this repo.
- [ ] On Azure Repos: the `init-order` build-validation policy on `<base>` is required, and its
      Build expiration reads `Immediately when <base> is updated` (Project settings > Repositories >
      the repo > Policies > `<base>`); or the PR body says `Governance: not enforced (<reason>)`.
- [ ] GitHub: the `cuevik-init-main` ruleset is active on `<base>` (pull request required, `init-order`
      required with strict policy, no bypass actors), or the PR body says it already existed; GitHub
      Actions is enabled so the `init-order` check can report.
- [ ] With a board recorded, its required workflows (§E.5) are on, or `missing` lists `workflows`;
      `Auto-add to project` names this repo.
- [ ] No plugin machinery (runner, registry, templates, roles, contracts) is in the diff.
