#!/usr/bin/env bash
# SessionStart hook: records this branch's baseline (once per branch, kept across sessions, /clear,
# compaction and loop rounds) and reminds Claude of anything that needs attention.
# Stdout is added to Claude's context.
set -uo pipefail

INPUT=$(cat)
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
kit_init "$(printf '%s' "$INPUT" | jq -r '.cwd // empty' 2>/dev/null)" || exit 0

command -v jq >/dev/null || echo "WARNING: jq is not installed, so the guardrails block every edit. Ask the user to install jq."

ensure_baseline

if where=$(on_protected_branch); then
  echo "You are on $where. Edits are blocked here: create a branch before changing files (git switch -c feat/<name>)."
fi

if [ -z "${CHECK_COMMANDS:-}" ]; then
  echo "Quality checks are not configured (.claude/quality.conf). Code changes can't be finished until they are: tell the user and suggest /setup-quality."
elif [ "${SETUP_VERIFIED:-}" != "yes" ]; then
  echo "The quality settings in .claude/quality.conf were pre-filled automatically and not yet verified. Tell the user and suggest /setup-quality to verify them."
fi

grep -q '<FILL' CLAUDE.md 2>/dev/null && echo "Note: CLAUDE.md still has unfilled <FILL: ...> lines. Ignore those lines and remind the user to fill them in."

SPEC=$(active_spec)
case "$(spec_status "$SPEC")" in
  approved)
    echo "Active spec: $SPEC (approved). Read it before working; implement exactly what it says."
    progress="${SPEC%.md}.progress.md"
    [ -f "$progress" ] && echo "Progress notes: $progress. Read them to see what is done and what is next." ;;
  draft)   echo "Active spec: $SPEC (draft, or changed since approval). Planning only: code edits are blocked until the user approves it." ;;
  missing) echo "The active spec $SPEC is missing. Ask the user whether to restore it or drop the plan." ;;
esac
exit 0
