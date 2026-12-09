#!/usr/bin/env bash
# Prints the whole change as a reviewer sees it in the pull request: everything on this branch since it
# left BASE_BRANCH (committed, uncommitted and new files). Used for every review, so a review never
# misses work from an earlier session or loop round.
set -uo pipefail

ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "Run inside a git repository." >&2; exit 1; }
cd "$ROOT" || exit 1
BASE_BRANCH=main
[ -f .claude/quality.conf ] && . .claude/quality.conf

if git rev-parse --verify -q "origin/$BASE_BRANCH" >/dev/null; then ref="origin/$BASE_BRANCH"
elif git rev-parse --verify -q "$BASE_BRANCH" >/dev/null; then ref="$BASE_BRANCH"
else echo "Base branch $BASE_BRANCH not found; set BASE_BRANCH in .claude/quality.conf." >&2; exit 1; fi
base=$(git merge-base HEAD "$ref")

git diff "$base" -- . ':(exclude).claude/.state' ':(exclude).claude/agent-memory*' ':(exclude)*.progress.md'
git ls-files --others --exclude-standard | grep -v '^\.claude/' | grep -v '\.progress\.md$' \
  | while IFS= read -r f; do git diff --no-index /dev/null "$f"; done
exit 0
