#!/usr/bin/env bash
# cuevik: the repo's default branch, which the plugins use as the base. The rules are branching.md's.
#
# Usage:  bash branching.sh default      print the default branch of origin, the name only
#
# Looked up in this order, first hit wins:
#   1. CUEVIK_BASE, when set: a script that has already looked it up passes it on, without a git call
#   2. origin itself: git ls-remote --symref origin HEAD
#   3. the clone's own record: refs/remotes/origin/HEAD
#
# Run it inside the project repo. It changes nothing.
#
# Exit: 0 found. 2 wrong usage. 3 not found: the caller asks the operator (branching.md).
# Bash 3.2 and Git Bash safe.

usage() { printf 'usage: branching.sh default\n' >&2; exit 2; }
[ "$#" -eq 1 ] && [ "$1" = "default" ] || usage

if [ -n "${CUEVIK_BASE:-}" ]; then printf '%s\n' "$CUEVIK_BASE"; exit 0; fi

# "ref: refs/heads/<name><TAB>HEAD"
NAME="$(git ls-remote --symref origin HEAD 2>/dev/null | tr -d '\r' \
  | sed -n 's|^ref: refs/heads/\(.*\)[[:space:]]HEAD$|\1|p' | head -n 1)"
if [ -z "$NAME" ]; then
  NAME="$(git symbolic-ref --quiet refs/remotes/origin/HEAD 2>/dev/null)"
  NAME="${NAME#refs/remotes/origin/}"
fi
[ -n "$NAME" ] || {
  printf 'branching.sh: the default branch of origin was not found. Run: git remote set-head origin <branch>\n' >&2
  exit 3
}
printf '%s\n' "$NAME"
