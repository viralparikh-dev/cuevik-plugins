#!/usr/bin/env bash
# Tests contracts/branching/branching.sh against real temporary git repos.
#
# Usage:  bash scripts/test-branching.sh
# Needs:  git, jq (see scripts/test-lib.sh, which holds the helpers)

source "$(dirname "${BASH_SOURCE[0]}")/test-lib.sh"
SCRIPT="$ROOT/contracts/branching/branching.sh"
unset CUEVIK_BASE

server_head() { git -C "$WORK/case$CASES/origin.git" symbolic-ref HEAD "refs/heads/$1"; }
move_to() { git -C "$REPO" push -q origin "main:refs/heads/$1"; server_head "$1"; }   # a new default branch on origin
is() { code 0; [ "$OUT" = "$1" ] || fail "expected the output to be exactly: $1"; }

NAME="a main repo"; new_repo
run default; is main

NAME="a develop repo"; new_repo; move_to develop
run default; is develop

NAME="a slash in the name is kept"; new_repo; move_to release/next
run default; is release/next

NAME="the server wins over a stale local origin/HEAD"; new_repo
git -C "$REPO" remote set-head origin main; move_to develop
run default; is develop

NAME="origin unreachable: the local origin/HEAD"; new_repo
git -C "$REPO" remote set-head origin main; rm -rf "$WORK/case$CASES/origin.git"
run default; is main

NAME="nothing to go on: exit 3 with what to run"; new_repo
rm -rf "$WORK/case$CASES/origin.git"
run default; code 3; has "branching.sh: the default branch of origin was not found. Run: git remote set-head origin <branch>"

NAME="an origin with no branches yet: exit 3"; new_repo
git init -q --bare -b main "$WORK/case$CASES/empty.git"
git -C "$REPO" config --unset "url.$(native "$WORK/case$CASES/origin.git").insteadOf"
git -C "$REPO" remote set-url origin "$WORK/case$CASES/empty.git"
git -C "$REPO" update-ref -d refs/remotes/origin/main
run default; code 3

NAME="CUEVIK_BASE is taken as it is"; new_repo
export CUEVIK_BASE=trunk; run default; is trunk; unset CUEVIK_BASE

NAME="usage"; new_repo
run; code 2
run nope; code 2
run default extra; code 2

finish branching
