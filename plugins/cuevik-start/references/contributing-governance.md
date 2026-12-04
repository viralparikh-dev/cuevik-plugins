# CONTRIBUTING.md Governance Layer (shared content)

`00-bootstrap` writes the content between the `BEGIN CONTENT` / `END CONTENT` markers below to
the project's `CONTRIBUTING.md`, verbatim. It is fixed text, not a template: there is nothing to
interview for, and `09-finalize` depends on the `INITIATION-ONLY` markers being exact. The one
substitution: each `main` in backticks, here and in the Express block below, is written as `<base>`,
the repo's default branch (`references/contracts/branching/branching.md`). On a repo whose default
branch is `main` the text is unchanged.

- No `CONTRIBUTING.md` on `<base>`: write the content as the whole file.
- `CONTRIBUTING.md` already on `<base>`: keep the existing text verbatim and insert the content
  after the file's first `#` heading, without the content's own `# Contributing` line (see
  `skills/00-bootstrap/SKILL.md`).

Layers written later, never here:

- **Tooling layer** — appended by `04-tech-stack` from `docs/TECH-STACK.md`.
- **Development-phase stub** — `09-finalize` replaces the `INITIATION-ONLY` block with it.

<!-- markdownlint-disable MD025 -->
<!-- BEGIN CONTENT -->
# Contributing

## Review flow

- Every change reaches `main` through a pull request (PR) from its own branch, created from an
  up-to-date `main`.
- A change is final only when its PR is merged to `main`. Branch content is a draft.
- A PR's branch is deleted when the PR merges (on GitHub the repo's auto-delete head branches
  setting; on Azure Repos each PR is created to delete its source branch when it completes).
- `main` is protected, on GitHub by the `cuevik-init-main` ruleset and on Azure Repos by the
  required `init-order` build-validation policy: changes arrive only through PRs, and direct push,
  deletion and force-push are blocked. During initiation each PR must also be up to date with
  `main` and pass the `init-order` check, which gates `init/*` branches only. Once initiation is
  complete, `/cuevik-start:cleanup` offers to relax the up-to-date requirement; the branch's rules
  on the code host show which apply now.

## Commit convention

Use [Conventional Commits](https://www.conventionalcommits.org/): `type: summary`, where `type` is
one of `feat`, `fix`, `docs`, `chore`, `refactor`, `test`, `build`, `ci`.

## Direct-push rule

- Never push to `main`. The one exception is the empty `chore: initialize repository` commit
  `/cuevik-start:00-bootstrap` pushes to a new or empty repo; it holds no files.
- Never force-push a branch someone else may have pulled.

<!-- BEGIN INITIATION-ONLY -->
## Initiation branching and self-review gate

Project initiation runs as ten `/cuevik-start` steps, one session and one PR per step.

### Branch per step

| Step | Branch | Writes |
| --- | --- | --- |
| `00-bootstrap` | `init/bootstrap` | `CONTRIBUTING.md` (this governance layer), `.cuevik/`, `.markdownlint.json` |
| `01-product-concept` | `init/product-concept` | `docs/PRODUCT.md` |
| `02-product-requirements` | `init/product-requirements` | `docs/PRD.md` |
| `03-architecture` | `init/architecture` | `docs/ARCHITECTURE.md` |
| `04-tech-stack` | `init/tech-stack` | `docs/TECH-STACK.md`, `CONTRIBUTING.md` tooling layer |
| `05-test-strategy` | `init/test-strategy` | `docs/TEST-STRATEGY.md` |
| `06-ai-tool-guide` | `init/ai-tool-guide` | `docs/AI-TOOL-GUIDE.md`, tool adapters |
| `07-readme` | `init/readme` | `README.md` |
| `08-backlog` | `init/backlog` | `docs/BACKLOG.md`, epic and story issues |
| `09-finalize` | `init/finalize` | `CONTRIBUTING.md` (removes this block) |

- One branch per step, created from an up-to-date `main`.
- `main` holds only merged, final documents.
- A step may **start** while the previous step's PR is still open — you can work one step ahead of
  the review queue. You may not start more than one step ahead: every step before the previous one
  must already be merged.
- Merge order is enforced on `main` by the `init-order` check (a GitHub ruleset and workflow, or an
  Azure Repos branch policy and pipeline): a step's PR cannot merge until the previous step's PR
  has merged. Each branch must also be up to date with `main` before merging (on Azure Repos the
  check's run goes stale when `main` moves, and runs again).
- Block and regenerate: if an upstream document changes on `main` after you branched (for example
  the previous step's PR was revised in review), regenerate this step against the new version
  before merging it. The up-to-date requirement surfaces the change; regenerating is your call.

### Self-review gate

Initiation is solo and process-enforced: no second reviewer is required (on GitHub an author cannot
approve their own PR), so this checklist is the approval. Complete it in the PR before merging any `init/*` PR:

- [ ] At least a few hours, ideally a full day, have passed since writing the document
      (fresh-eyes pass).
- [ ] The document covers every section its step requires.
- [ ] No upstream document changed on `main` after this branch was created. If one did, this
      document was regenerated against the new version.
- [ ] The change is in a PR. Nothing was pushed to `main` directly, apart from bootstrap's empty
      initial commit.
<!-- END INITIATION-ONLY -->
<!-- END CONTENT -->

## Express variant of the initiation-only block

`/cuevik-start:express` writes the CONTENT text above with the whole `INITIATION-ONLY` block (both
marker lines included) replaced by the text between the `BEGIN EXPRESS BLOCK` / `END EXPRESS
BLOCK` markers below. The `INITIATION-ONLY` markers stay exact so `09-finalize`, `status` and
`00-bootstrap`'s "already bootstrapped" check work on an Express repo unchanged. The self-review
gate is the same text as in the block above: change one, change both.

<!-- BEGIN EXPRESS BLOCK -->
<!-- BEGIN INITIATION-ONLY -->
## Initiation branching and self-review gate

Project initiation runs as the `/cuevik-start:express` lane: one session and one PR, from the
branch `init/express`, which writes `CONTRIBUTING.md`, `.cuevik/`, `.markdownlint.json`,
`docs/PRODUCT.md`, `docs/PRD.md` and `docs/BACKLOG.md`.

### Self-review gate

Initiation is solo and process-enforced: no second reviewer is required (on GitHub an author cannot
approve their own PR), so this checklist is the approval. Complete it in the PR before merging any `init/*` PR:

- [ ] At least a few hours, ideally a full day, have passed since writing the document
      (fresh-eyes pass).
- [ ] The document covers every section its step requires.
- [ ] No upstream document changed on `main` after this branch was created. If one did, this
      document was regenerated against the new version.
- [ ] The change is in a PR. Nothing was pushed to `main` directly, apart from bootstrap's empty
      initial commit.
<!-- END INITIATION-ONLY -->
<!-- END EXPRESS BLOCK -->
