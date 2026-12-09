#!/usr/bin/env bash
# PreToolUse hook for the read-only review agents (set in their frontmatter): persistent memory gives
# them Write and Edit, and this keeps those tools inside the agent's own memory folder.
# Usage: memory-only.sh <agent-name>
set -uo pipefail

INPUT=$(cat)
command -v jq >/dev/null || { echo "Blocked: jq is not installed." >&2; exit 2; }
NAME="${1:?agent name required}"
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
kit_init "$(printf '%s' "$INPUT" | jq -r '.cwd // empty' 2>/dev/null)" || true

FILE=$(printf '%s' "$INPUT" | jq -r '.tool_input.file_path // .tool_input.notebook_path // empty')
[ -z "$FILE" ] && exit 0
REL=$(rel_path "$FILE")
case "$REL" in
  ".claude/agent-memory/$NAME/"*) exit 0 ;;
  "$MAIN_ROOT/.claude/agent-memory/$NAME/"*) exit 0 ;;   # memory kept in the main checkout while reviewing a worktree
esac
echo "Blocked: $NAME is a read-only reviewer. It may write only to .claude/agent-memory/$NAME/. Report the change you would make as a finding instead." >&2
exit 2
