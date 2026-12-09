#!/usr/bin/env bash
# PostToolUse hook (Edit|Write|MultiEdit): formats the file Claude just edited with FORMAT_COMMAND
# from .claude/quality.conf ({file} = the file's path). Does nothing when it isn't set. Never blocks.
set -uo pipefail

INPUT=$(cat)
FILE=$(printf '%s' "$INPUT" | jq -r '.tool_input.file_path // empty')
if [ -z "$FILE" ] || [ ! -f "$FILE" ]; then exit 0; fi
# Run from the checkout that holds the file (a worktree, for background sessions and isolated subagents).
cd "$(dirname "$FILE")" 2>/dev/null && cd "$(git rev-parse --show-toplevel 2>/dev/null || echo "${CLAUDE_PROJECT_DIR:-.}")" || exit 0

FORMAT_COMMAND=""
[ -f .claude/quality.conf ] && . .claude/quality.conf
[ -z "$FORMAT_COMMAND" ] && exit 0

quoted=$(printf '%q' "$FILE")
bash -c "${FORMAT_COMMAND//\{file\}/$quoted}" >/dev/null 2>&1
exit 0
