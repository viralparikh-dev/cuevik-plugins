# The branching core

One script, `branching.sh`, answers which branch the plugins build on. Skills load this file;
skills and plugin scripts run the script and never work the answer out themselves.

## The default branch

Every plugin uses the repo's **default branch** as its base: branches are cut from it, pull requests
target it, and `.cuevik/` is read from it. There is no setting that names another branch.

In a skill, `<base>` stands for that name. Look it up once, before the first command that needs it:

```sh
bash "${CLAUDE_PLUGIN_ROOT}/references/contracts/branching/branching.sh" default
```

| Operation | Result |
|---|---|
| `branch.default` (`default`) | the branch name only, e.g. `main` or `develop` |

It asks `origin` first, then reads the clone's `refs/remotes/origin/HEAD`. `CUEVIK_BASE`, when set,
is taken as the answer without a git call: a script that has looked the name up passes it on to the
scripts it runs.

| Exit | Meaning |
|---|---|
| 0 | found |
| 2 | wrong usage |
| 3 | not found: ask, as below |

A name with a `/` in a `<rev>:<path>` argument is rewritten by Git Bash on Windows, and the read
fails on a file that exists. There, write the commit id `git rev-parse <base>` prints in its place:
`git show <sha>:<path>`.

## When it is not found (exit 3)

Neither `origin` nor the clone says which branch is the default: `origin` could not be reached and
the clone has no record, or `origin` has no branch yet. A skill that is creating the repo's first
branch decides that itself (`cuevik-start`'s `00-bootstrap` pushes `main`). Any other skill:

1. asks the operator, as one open question: `Which branch is this repo's default branch?`;
2. runs `git fetch origin`, then `git remote set-head origin <answer>`, which records it in this
   clone;
3. looks it up again.

Never guess a name, and never assume `main`. The recorded name is used only while `origin` gives no
answer: when it does, its answer wins.
