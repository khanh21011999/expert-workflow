#!/usr/bin/env bash
# UserPromptSubmit hook: adds the workflow state (branch, active spec and its status, setup) to every
# prompt, so a plain request is routed the way /do would route it. Reads files only; never blocks.
set -uo pipefail

INPUT=$(cat)
command -v jq >/dev/null || exit 0
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
kit_init "$(printf '%s' "$INPUT" | jq -r '.cwd // empty' 2>/dev/null)" || exit 0

branch=$(current_branch); [ -z "$branch" ] && branch="detached HEAD"
state="branch $branch"
on_protected_branch >/dev/null && state="$state (protected: edits are blocked here)"
spec=$(active_spec)
if [ -n "$spec" ]; then state="$state; active spec $spec: $(spec_status "$spec")"; else state="$state; no active spec"; fi
[ -z "${CHECK_COMMANDS:-}" ] && state="$state; quality checks not configured (/setup-quality)"
[ -n "${CHECK_COMMANDS:-}" ] && [ "${SETUP_VERIFIED:-}" != "yes" ] && state="$state; setup not verified (/setup-quality)"

msg="Workflow state: $state. If this prompt asks for work without naming a slash command, choose and follow a workflow as .claude/skills/do/SKILL.md describes."
jq -n --arg c "$msg" '{hookSpecificOutput: {hookEventName: "UserPromptSubmit", additionalContext: $c}}'
exit 0
