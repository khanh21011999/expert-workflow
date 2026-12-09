#!/usr/bin/env bash
# PostToolUse hook (Edit|Write|MultiEdit): formats the file Claude just edited with FORMAT_COMMAND
# from .claude/quality.conf ({file} = the file's path). Does nothing when it isn't set. Never blocks.
set -uo pipefail

FILE=$(jq -r '.tool_input.file_path // empty')
if [ -z "$FILE" ] || [ ! -f "$FILE" ]; then exit 0; fi
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0

FORMAT_COMMAND=""
[ -f .claude/quality.conf ] && . .claude/quality.conf
[ -z "$FORMAT_COMMAND" ] && exit 0

quoted=$(printf '%q' "$FILE")
bash -c "${FORMAT_COMMAND//\{file\}/$quoted}" >/dev/null 2>&1
exit 0
