# Configurable branching strategy Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** cuevik works on a repo whose default branch is not `main`, and lets a team choose its own branch names and merge style, with no change in behaviour for a repo that configures nothing.

**Architecture:** one shared script, `contracts/branching/branching.sh`, copied into the three plugins like the other contracts. It finds the default branch (phase 1), then renders and matches branch names (phases 3 and 4). Scripts and skills ask it instead of writing `main` or `ship/...` themselves.

**Tech Stack:** Bash 3.2 and Git Bash, `git`, `gh` / `az`, `jq` (only when the config has a `branching` block), JSON Schema 2020-12, GitHub Actions, Azure Pipelines.

**Spec:** the Decisions section below.

## Decisions

| # | Decision |
| --- | --- |
| D1 | The base branch is always the repo's default branch. There is no `base` config key. |
| D2 | Default branch lookup: `git ls-remote --symref origin HEAD`, then local `origin/HEAD`, then ask the operator and save with `git remote set-head origin <branch>`. |
| D3 | The config schema is bumped once. Existing repos run `/cuevik-start:migrate`. |
| D4 | `{initials}` is allowed only in `nested` step names, matched as a wildcard among PRs into the story branch. Two different matching branches for one step stop the gate. |
| D5 | No ruleset on container branches. |
| D6 | The slug is derived from matching branches, then from the `docs/ship/<id>-<slug>/` folder. It is not stored in the References block. |
| D7 | `cuevik-docs` and `adopt` are in scope. |
| D8 | `init` asks; the setup lanes write. `{initials}` is asked by `cuevik-ship:init`. |
| D9 | `direct` is deferred. `nested` comes first. |
| D10 | Plugin versions are bumped once, in the release PR. |
| D11 | Story → initiative and initiative → base PRs are opened by a person. Cleanup deletes a story branch only after its story → initiative PR merged. |

## Global Constraints

- A repo with no `branching` block and default branch `main` gets the same branch names, PR targets and gate results as today.
- No schema version numbers in plugin prose (`check-contracts.py` fails them). Say "the current schemaVersion".
- Edit shared files under `contracts/`, then `python scripts/check-contracts.py --sync`.
- `<sha>:<path>`, never `origin/<branch>:<path>` (Git Bash rewrites it).
- Do not touch `~/.claude-lw/plugins/marketplaces/cuevik-plugins`.
- No unrelated refactors or reformatting. Report adjacent problems.
- Names with a real company prefix stay out of the repo: examples use `acme/`.
- Start has no configurable names: its branches stay `init/<slug>`. The ruleset keeps the name `cuevik-init-main`.

## Delivery

```text
main
 └─ feat/branching                      integration branch
     ├─ feat/branching-p1-default   → PR into feat/branching
     ├─ feat/branching-p2-schema    → PR into feat/branching
     ├─ feat/branching-p3-names     → PR into feat/branching
     └─ feat/branching-p4-nested    → PR into feat/branching
 release PR: feat/branching → main   (version bumps, guides, README)
```

- CI runs only on PRs into `main`. A **draft** release PR opened after phase 1 gives Ubuntu and Windows runs on every merge into `feat/branching`. It stays red on the version check until the release commit, and the steps after that check (guides, plugin validate) are skipped until then: run those locally.
- Nothing is pushed, opened or merged without Viral's yes. Viral merges in the UI.
- Release versions: start `0.14.0`, ship `0.18.0`, docs `0.8.0`.

**Local check set** (every phase, before its PR; "all checks" below):

```bash
python scripts/check-contracts.py && python scripts/check-generic-names.py && python scripts/check-frontmatter.py \
 && python scripts/check-init-order.py && python scripts/gen-steps-table.py --check
for s in branching init-state cleanup ship-state ship-cleanup ship-refs tracker codehost; do bash scripts/test-$s.sh || echo "FAILED $s"; done
claude plugin validate . && for p in plugins/*/; do claude plugin validate "$p"; done
```

## Review Focus

| Failure | Expected | Test in |
| --- | --- | --- |
| Default branch name holds a slash (`release/next`) | Used whole | Task 1 |
| Default branch renamed on the server after the clone | The server's answer wins over the stale local `origin/HEAD` | Task 1 |
| Repo has both `main` and `develop`, default `develop`, `.cuevik/` only on `develop` | Gates read `develop` | Tasks 3, 4 |
| Issue 4 and issue 41 under a custom template | Never match each other | Phase 3 |
| Two developers push the same nested step with different initials | Gate stops and names both | Phase 4 |

---

## Phase 1: default branch (all three plugins, no config change)

### Task 1: the resolver contract

**Files:**
- Create: `contracts/branching/{branching.sh,branching.md,README.md}`, `scripts/test-branching.sh`
- Modify: `contracts/consumers.json` (`"branching": ["cuevik-start", "cuevik-docs", "cuevik-ship"]`), `.github/workflows/checks.yml:92` (add `branching` to `suites`)

**Interfaces (produces):** `bash branching.sh default` prints the branch name only. Exit 0 found, 2 usage, 3 not found with stderr `branching.sh: the default branch of origin was not found. Run: git remote set-head origin <branch>`. `CUEVIK_BASE`, when set, is printed without any git call.

- [ ] **Step 1: failing test** `scripts/test-branching.sh`

```bash
source "$(dirname "${BASH_SOURCE[0]}")/test-lib.sh"
SCRIPT="$ROOT/contracts/branching/branching.sh"
server_head() { git -C "$WORK/case$CASES/origin.git" symbolic-ref HEAD "refs/heads/$1"; }
move_to() { git -C "$REPO" push -q origin "main:refs/heads/$1"; server_head "$1"; }

NAME="main"; new_repo; run default; code 0; [ "$OUT" = main ] || fail "not main"
NAME="develop"; new_repo; move_to develop; run default; code 0; [ "$OUT" = develop ] || fail "not develop"
NAME="slash"; new_repo; move_to release/next; run default; [ "$OUT" = release/next ] || fail "cut"
NAME="server wins over a stale origin/HEAD"; new_repo; git -C "$REPO" remote set-head origin main
move_to develop; run default; [ "$OUT" = develop ] || fail "stale"
NAME="unreachable: local origin/HEAD"; new_repo; git -C "$REPO" remote set-head origin main
rm -rf "$WORK/case$CASES/origin.git"; run default; code 0; [ "$OUT" = main ] || fail "no fallback"
NAME="nothing to go on"; new_repo; git -C "$REPO" remote set-head origin -d
rm -rf "$WORK/case$CASES/origin.git"; run default; code 3; has 'git remote set-head origin <branch>'
NAME="CUEVIK_BASE"; new_repo; export CUEVIK_BASE=trunk; run default; [ "$OUT" = trunk ] || fail "ignored"; unset CUEVIK_BASE
NAME="usage"; new_repo; run; code 2; run nope; code 2
finish branching
```

- [ ] **Step 2:** `bash scripts/test-branching.sh` fails (no script).
- [ ] **Step 3:** write `branching.sh` (order of D2), `branching.md` (the operation, and what a skill does on exit 3: ask, `git fetch origin`, `git remote set-head origin <answer>`, re-run), `README.md` in the shape of `contracts/codehost/README.md`.
- [ ] **Step 4:** `python scripts/check-contracts.py --sync`, then `bash scripts/test-branching.sh` passes.
- [ ] **Step 5:** commit `feat(contracts): find the default branch`.

### Task 2: code host and tracker read config from the default branch

**Files:** Modify `contracts/codehost/{codehost.sh,codehost.md}`, `contracts/tracker/{tracker.sh,tracker.md}`; test `scripts/test-codehost.sh`, `scripts/test-tracker.sh`.

**Interfaces:** consumes `../branching/branching.sh default`. Both scripts read `.cuevik/config.json` from `origin/<base>`.

- [ ] Failing case in each suite: config with the Azure settings committed to `develop` only, server HEAD `develop` → `kind` prints `azure-devops`.
- [ ] Implement; sync; both suites pass; commit.

### Task 3: start scripts

**Files:** Modify `plugins/cuevik-start/scripts/{init-state.sh,cleanup.sh}`; test `scripts/test-init-state.sh`, `scripts/test-cleanup.sh`.

- [ ] Failing cases on a `develop` repo: `init-state.sh` heading reads `origin/develop @ <sha>`, a step PR merged into `develop` counts as `merged`, and one merged into `main` does not; `cleanup.sh delete` switches to `develop`.
- [ ] Each script resolves once, exports `CUEVIK_BASE`, and uses it for `--base`, `origin/<base>`, `checkout` and messages. The `adopted` check before the fetch tries `origin/<base>` then `<base>`.
- [ ] All existing cases pass unchanged; commit.

### Task 4: ship scripts

**Files:** Modify `plugins/cuevik-ship/scripts/ship-state.sh`; test `scripts/test-ship-state.sh`, `scripts/test-ship-cleanup.sh`, `scripts/test-ship-refs.sh`.

- [ ] Failing cases on a `develop` repo with `.cuevik/` on `develop` only: `02-audit-prd` and `07-execute-plan` rows show base `develop`; `03-create-backlog` passes on a docs PR `MERGED develop`; its stop message says `merge it into develop first`.
- [ ] Implement in `ship-state.sh` (`STEPS_TABLE`, `MAIN_SHA`, the `MERGED <base>` case, messages). `ship-cleanup.sh` and `ship-refs.sh` change only if a case fails.
- [ ] All suites pass; commit.

### Task 5: merge-order check, ruleset, Azure policy

**Files:** Modify `plugins/cuevik-start/references/{ruleset-main.json,workflows/cuevik-init-order.yml,pipelines/cuevik-init-order.yml}`.

The two check files stay byte-identical in every repo, so `migrate`'s comparison keeps working.

- [ ] Ruleset: `"include": ["~DEFAULT_BRANCH"]`.
- [ ] Workflow: drop `branches: [main]`; job gets `if: github.base_ref == github.event.repository.default_branch`; `gh pr list` uses `--base "$GITHUB_BASE_REF"`.
- [ ] Pipeline: add env `TARGET_BRANCH: $(System.PullRequest.TargetBranch)` and query that ref.
- [ ] `python scripts/check-init-order.py` passes; commit.

Not testable locally: whether GitHub and Azure accept these. Covered by the live smoke test.

### Task 6: start skill and reference text

**Files:** Modify under `plugins/cuevik-start/`: `skills/*/SKILL.md`, `references/{runner.md,steps.yml,contributing-governance.md,roles/*.md}`, `README.md`.

- [ ] Load `branching.md` where `codehost.md` is loaded; write `<base>` for the default branch.
- [ ] `00-bootstrap` §C.1: no "must be `main`" stop. §B.2, §B.3: use the repo's default or current branch. §R.2: keep an existing repo's default branch; only a new or empty repo gets `main`. §R.6: `--branch <base>`.
- [ ] `00-bootstrap` §F and `express`: writing the governance text, replace each backticked `main` with `<base>`; the reviewer checklist says so. With `main` the file is unchanged.
- [ ] `git init -b main` stays (a new repo's default).
- [ ] All checks; commit.

### Task 7: ship and docs text

**Files:** Modify `plugins/cuevik-ship/{references/*.md,skills/*/SKILL.md,README.md}`, `plugins/cuevik-docs/{skills/audit/SKILL.md,skills/update/SKILL.md,README.md}`.

- [ ] Same substitution. "main checkout" (the git worktree term) stays.
- [ ] Leftover check, each remaining hit listed in the PR as deliberate:

```bash
git grep -nE 'origin/main|--base main|refs/heads/main|checkout main|main:\.cuevik' -- plugins contracts
git grep -nwE 'main' -- plugins contracts | grep -v 'main checkout'
```

- [ ] All checks; commit.

---

## Phase 2: schema and migrate

**Files:** `contracts/config/{config.schema.json,config.example.json,README.md}`, `plugins/cuevik-start/skills/{migrate,00-bootstrap,express,adopt}/SKILL.md`, `scripts/test-lib.sh` (fixtures move to the new `const`).

New optional block, every field optional:

```json
"branching": {
  "mergeStyle": "parked",
  "levels": { "story": "ship/{id}-{slug}/issue", "initiative": null },
  "names": { "ship": { "step": "ship/{id}-{slug}/{step}" } },
  "previous": []
}
```

- `mergeStyle` enum is `["parked"]` here; phase 4 adds `"nested"` (adding a value needs no second bump).
- `previous`: earlier `{levels, names}` sets, so branches made under old names are still found (names are changed only through `migrate`).

Tasks:

- [ ] Schema: `const` + 1, the block with `additionalProperties: false`. Test: example validates; a `base` key and `mergeStyle: "flat"` are rejected; `--sync` leaves copies identical.
- [ ] `migrate`: adds the block with the defaults. It also replaces `.azure-pipelines/cuevik-init-order.yml` when it differs (today it handles only the GitHub workflow).
- [ ] Bootstrap §F, express and adopt write the block with the defaults. No question yet: there is nothing to choose until phase 3.
- [ ] Shell fixtures updated; all checks; commit.

## Phase 3: custom names on `parked`

**Files:** `contracts/branching/*`, `plugins/cuevik-ship/{scripts/*.sh,references/*.md,skills/*}`, `plugins/cuevik-start/{references/branching-question.md (new),skills/{init,00-bootstrap,adopt,migrate}/SKILL.md}`, `scripts/test-{branching,ship-state,ship-cleanup,ship-refs}.sh`.

**Interfaces (produces):**

```text
branching.sh validate [<config-file>]            exit 0; or 1, one line per broken rule
branching.sh name story|step <id> <slug> [<step>]
branching.sh target <step> <id> <slug>           "<start-ref><TAB><pr-base>"
branching.sh slugs <id>                          slugs from remote, local, worktrees, docs/ship/ on <base>
branching.sh issues                              ids with work in flight
```

**Validation rules:** every template holds `{id}` and `{slug}`; the step template holds `{step}`; only tokens valid there; no rendered name equals, or is a path prefix of, another; every rendered name passes `git check-ref-format --branch`.

Tasks:

- [ ] Resolver, tests first: the default names equal today's byte for byte for all six step branches and the story branch; one failing case per validation rule; `feature/{id}-{slug}-{step}` finds the right slug for 4 with 41 present, and the reverse; a name from `previous` is still found.
- [ ] `ship-state.sh` and `ship-cleanup.sh` use the resolver. Cleanup deletes exact rendered names; `prefix/*` globs remain only for the default templates. The tag stays `ship-archive/<id>-<slug>`.
- [ ] Ship references and skills call `name` / `target` instead of spelling names; `ship:init`'s in-flight list uses `issues`.
- [ ] Question in `branching-question.md`: `Default names (Recommended)` / `Custom names` (typed in chat, checked with `validate`). `start:init` asks and passes it on; `00-bootstrap` and `adopt` confirm and write; `express` skips.
- [ ] `migrate`: change names, appending the old set to `previous`.
- [ ] Docs: tokens, rules, default and custom examples. All checks; commit.

## Phase 4: `nested`

Needs `backlogModel` `epic-grouped`. Initiative from the default branch, story from the initiative, steps from and into the story branch.

- [ ] Schema: add `"nested"`; `nested` with `flat` is rejected (schema and `validate`).
- [ ] Resolver: `name initiative`; `{initials}` per D4, valid only in a nested step name; example `acme/initiative/{id}-{slug}`, `acme/story/{id}-{slug}`, `acme/dev/{initials}/{id}-{slug}-{step}`.
- [ ] Initiative id from the References `Epic:` line, or the parent link on Azure Boards.
- [ ] Ship creates the story branch where 01 creates the issue branch today, and asks before pushing a missing initiative branch.
- [ ] Gates: previous step merged into the story branch. Cleanup: needs story → initiative merged; deletes another developer's step branch only when its PR is merged or closed.
- [ ] `ship:init` asks for `cuevik.initials` once and offers to save it with `git config --global`.
- [ ] Add `Nested` to the question. Docs. Tests for each rule above; all checks; commit.

**Open, to settle before phase 4 starts:** GitHub closes an issue from `Closes #n` only for a PR into the default branch, so in `nested` the code PR does not close it, and the board does not move. Proposed: cuevik reminds the person to put `Closes #n` in the initiative → base PR.

## Release

- [ ] Versions: start `0.14.0`, ship `0.18.0`, docs `0.8.0`. README version table; `python docs/guides/build_docs.py --write`, then `--check`.
- [ ] Scratch repos, dry runs of `init-state.sh`, `ship-state.sh`, `ship-cleanup.sh <n> plan`: `main` with no config (output compared with `main`'s scripts), `develop`, `parked` custom, `nested`.
- [ ] Config example validates in both plugins; `check-contracts.py` shows copies identical.
- [ ] Leftover greps, including `ship/<n>`.
- [ ] All checks; the draft PR turns green; mark it ready.
- [ ] Live tests, asked first: cuevik-sandbox once per phase; the second test repo once, at the end.
- [ ] Report what is not verified.

## Deferred: `direct`

Not planned in detail. It reverses "`docs/ship/` never reaches the default branch" and changes gates, permalinks, the archive tag, cleanup and the docs audit. Decide after phase 4.

## Not verified yet

- Whether Azure Repos answers `ls-remote --symref`. If not, the local `origin/HEAD` is used, which git sets at clone.
- Skill text is checked by grep and frontmatter only, until the live tests.
