---
name: cleanup
description: Tidies up after cuevik-start. Deletes the local init/* branches whose step PR is merged (the code host already deleted the remote ones), skipping and reporting any that are not, and once 09-finalize is merged records the End date of the last initiation story and of the initiation epic on the board and offers to relax the up-to-date rule on the default branch. Lists everything and asks first. Run it in the project folder, any time, typically after 09-finalize merges.
disable-model-invocation: true
---

# cleanup

Tidies the operator's machine and the board after initiation. It deletes only **local**
branches, never a remote branch, a file, a commit or an issue, and changes nothing until the
operator says yes. The one change it can make to the repo's settings, relaxing the initiation
ruleset (§3), needs its own choice. The current folder is the project repo. It takes no arguments. Run every
command through the Bash tool.

Load `${CLAUDE_PLUGIN_ROOT}/references/steps.yml` (which step is last) and, for the board update,
the board core `${CLAUDE_PLUGIN_ROOT}/references/contracts/board/board.md` and runner §7 (Field
lookup, Item lookup, Set a value) in `${CLAUDE_PLUGIN_ROOT}/references/runner.md`. If either fails to
load, stop and output: `Error: <file> could not be loaded.` Never hardcode a step list.

`<base>` below is the repo's default branch, as
`${CLAUDE_PLUGIN_ROOT}/references/contracts/branching/branching.md` says; load that file and look it
up before the first command that needs it.

This is not a numbered step: it does not follow the runner's workflow, opens no PR and has no
story. Ask with `AskUserQuestion` (runner, Asking The Operator).

## 1. Plan

```sh
bash "${CLAUDE_PLUGIN_ROOT}/scripts/cleanup.sh" plan
```

Run it once, silently.

| The script | Do |
| --- | --- |
| exits 0 | Go on to §2 with its output. |
| exits 1 | Its last line is the whole answer: output it and stop. It is a preflight failure (not a git repo, not the repo root, the code host's CLI not signed in, no fetch) or a code host query that failed. |
| cannot be run, or exits with anything else | Output `Error: cleanup.sh could not be run: <what the shell said>` and stop. There is no other way to decide what is safe to delete. |

It fetches `origin`, then looks at every local `init/*` branch, whether or not `steps.yml` names
it. A branch is **safe to delete** when a PR from it was merged into `<base>` and the branch's tip is
exactly that PR's last commit: a squash or rebase merge leaves the branch "unmerged" to git, so
`git branch -d` would refuse it, and the PR's commit id is the proof. Commits made after the PR's
last push are never deleted. Its output has these sections:

- `== branches`: `delete|<branch>|<pr>` for a safe one, `skip|<branch>|<reason>` for the others
  (no merged PR, with an open PR's number if there is one; local commits not in the PR; checked
  out with uncommitted changes).
- `== current`: the checked-out branch and whether the working tree is clean. A safe branch that is
  checked out is deleted after `git checkout <base>`, which the script does itself.
- `== remote`: `init/*` branches still on `origin`, left by a closed, unmerged PR. Report them; this
  command never deletes one.
- `== last_step`: the last step's id, the branch its merged PR was on and the date it merged
  (`YYYY-MM-DD`), or `-` when it has not merged.

## 2. Board End dates

Only when `merged:` in `== last_step` is a date. Otherwise skip this section and say initiation is
not complete yet.

1. `git show origin/<base>:.cuevik/config.json` (or `<base>`, after a pull). `boardState` `none`: skip
   this section silently; there is no board to update. No `initiation` key: skip, and say
   initiation is not tracked in issues.
2. The End date is that `merged:` date. It goes on two items:
   `initiation.stories["<last step's slug>"]` and `initiation.epic`. (Every earlier story got its End
   date when the next step started, runner §7.)
3. Look them up as runner §7 says. An item already showing that End date needs no change. A missing
   field or item: skip and report.

## 3. The initiation ruleset

Only when `merged:` in `== last_step` is a date: initiation is complete, so no `init/*` PR is left
for the `init-order` check to gate. Otherwise skip this section silently. Skip it silently too when
`.cuevik/config.json` has `origin` `adopted`: only `00-bootstrap` and `express` set the check up.
On Azure Repos (`codeHost.kind` `azure-devops`) follow §3a instead.

`00-bootstrap` set up the `cuevik-init-main` ruleset on `<base>` (`references/ruleset-main.json`). It
requires the `init-order` check and a branch that is up to date with `<base>` (`strict`). After
initiation the check passes every PR, but the up-to-date rule still applies to every PR: with
several issues in flight, each merge makes the others update their branch and re-run CI. That is
also a safety property: each PR is checked against the latest `<base>`.

1. `<owner>/<repo>` is `gh repo view --json nameWithOwner --jq .nameWithOwner`. Find the ruleset:
   `gh api repos/<owner>/<repo>/rulesets --jq '.[] | select(.name=="cuevik-init-main") |
   .id'`. No line: skip this section, saying the ruleset is not there. Then read it:
   `gh api repos/<owner>/<repo>/rulesets/<id>`. Its `required_status_checks` rule no longer lists
   `init-order`: it was relaxed before; skip silently.
2. Print what the rule does, then ask `Keep the up-to-date rule on <base>?` with `Keep (Recommended)`
   (nothing changes) and `Relax` (drop the `init-order` check; when no other check is left in that
   rule, drop the rule and its up-to-date policy with it). A required check the team added keeps
   its rule and its `strict` setting: they are the team's, so say which were kept.
3. `Relax` adds one change to the §4 plan, with its commands:

   ```sh
   gh api repos/<owner>/<repo>/rulesets/<id> --jq '{name, target, enforcement, conditions, bypass_actors,
     rules: [.rules[] | if .type == "required_status_checks"
       then .parameters.required_status_checks |= map(select(.context != "init-order")) else . end
       | select(.type != "required_status_checks" or (.parameters.required_status_checks | length) > 0)]}' > <tmp>/ruleset.json
   gh api -X PUT repos/<owner>/<repo>/rulesets/<id> --input <tmp>/ruleset.json
   ```

   Pull requests, and the bans on direct push, deletion and force-push, stay. The
   `.github/workflows/cuevik-init-order.yml` file stays too: it passes every non-`init/*` PR.
   Removing it is an ordinary PR the operator may open. A failed call never stops cleanup: report
   GitHub's error (admin rights are needed) and carry on.

## 3a. The init-order policy on Azure Repos

`00-bootstrap` (§R.6) set up the required `init-order` build-validation policy on `<base>`, running
the `cuevik-init-order` pipeline. Its build goes stale as soon as `<base>` is updated: the
up-to-date rule. Do not delete the policy: it is also what keeps direct pushes off `<base>` (any
required policy does). Read it with `codehost.sh branch-policy <base>` (`codehost.sh` is
`bash "${CLAUDE_PLUGIN_ROOT}/references/contracts/codehost/codehost.sh"`): no `init-order` in
`requiredChecks` means there is nothing to relax; skip silently. Otherwise print what the rule
does, as for GitHub above, and say that relaxing it is one setting a project administrator changes:
Project settings > Repositories > the repo > Policies > `<base>` > `init-order`, Build expiration
`Never`. The policy then still requires a passing run, which every non-`init/*` PR gets. This
command changes nothing on Azure Repos: it adds no step to the §4 plan. Also say that the
pipeline's default branch was the setup branch (`init/bootstrap` or `init/express`), and that an
administrator can point it at `<base>` with `az pipelines update --id <id> --branch <base>` (its id:
`az pipelines list --name cuevik-init-order`).

## 4. Confirm, then act

Print one plan: the branches to delete (with their PR numbers), any `git checkout <base>`, the End
date updates and, after `Relax`, the ruleset change, with their commands in a fenced `sh` block,
and every skipped item with its reason. Nothing to do: say so and stop.

Ask once: `Delete <N> local branches and set <M> End dates? For more details, review my Plan that
I articulated above.` (`Yes` / `No, stop`), naming the ruleset change too when there is one. Only
`Yes` acts.

Then, in plan order, delete the branches with one call:

```sh
bash "${CLAUDE_PLUGIN_ROOT}/scripts/cleanup.sh" delete <branch> <branch> ...
```

It deletes each branch only if it is still safe at that moment, and stops at the first
`refused|<branch>|<reason>` line: report which were deleted and which was not, and do not delete
anything by another command. Never run `git branch -D` yourself. Then the board updates: a failed
board update never stops cleanup; report it and carry on.

## 5. Report

One short summary: branches deleted, branches skipped with why, End dates set or skipped, remote
`init/*` branches left on `origin`. End with: `Revise a document any time with /cuevik-docs:update
<document>.`
