#!/usr/bin/env bash
# Approve a spec. Run this yourself, in your own terminal outside Claude Code.
# Records the hash of the spec's exact content: if anyone changes the spec afterwards,
# it is a draft again and code edits are blocked until you approve the new version.
set -euo pipefail

ROOT=$(git rev-parse --show-toplevel)
cd "$ROOT"
STATE=.claude/.state
# Approvals are shared by every worktree of the repository (background sessions run in worktrees),
# so they are recorded in the main checkout.
COMMON=$(cd "$(git rev-parse --git-common-dir)" && pwd -P)
MAIN_ROOT="$ROOT"; [ "$(basename "$COMMON")" = ".git" ] && MAIN_ROOT=$(dirname "$COMMON")

SPEC="${1:-}"
if [ -z "$SPEC" ] && [ -f "$STATE/active-spec" ]; then
  SPEC=$(head -n 1 "$STATE/active-spec" | tr -d '\r')
fi
[ -n "$SPEC" ] && [ -f "$SPEC" ] || { echo "Usage: scripts/approve-spec.sh specs/<name>.md" >&2; exit 1; }

# Refuse a spec that still has template placeholders, unless you insist.
if [ "${2:-}" != "--force" ] && grep -nE '<[A-Za-z][^>]*>' "$SPEC" | grep -v '`' | head -5 | grep -q .; then
  echo "$SPEC still has unfilled template placeholders:" >&2
  grep -nE '<[A-Za-z][^>]*>' "$SPEC" | grep -v '`' | head -5 >&2
  echo "Fill them (or ask Claude to), or approve anyway with: scripts/approve-spec.sh $SPEC --force" >&2
  exit 1
fi

WHO=$(git config user.name || echo unknown) TODAY=$(date +%Y-%m-%d) \
  perl -pi -e 's/^Status:.*$/Status: approved ($ENV{TODAY}, $ENV{WHO})/i if $. == 1' "$SPEC"
mkdir -p "$STATE" "$MAIN_ROOT/.claude/.state"
git hash-object "$SPEC" >> "$MAIN_ROOT/.claude/.state/approvals"
echo "$SPEC" > "$STATE/active-spec"

head -n 1 "$SPEC"
echo "Approved. Claude can now implement $SPEC: /do build it (or /feature, or scripts/claude-loop.sh $SPEC)."
echo "Any later change to the spec makes it a draft again until you re-run this script."
