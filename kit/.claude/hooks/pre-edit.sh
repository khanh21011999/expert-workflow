#!/usr/bin/env bash
# PreToolUse hook (Edit|Write|MultiEdit|NotebookEdit). Blocks an edit when:
#   1. the file is protected: secrets, lock files, git internals, the guardrails, PROTECTED_PATHS
#   2. you are on a protected branch or a detached HEAD (work happens on a branch)
#   3. the planning gate says no:
#        draft spec    → only specs, decision records and spike notes may change
#        approved spec → code may change; editing the spec makes it a draft again (re-approval needed)
#        the active-spec pointer can't be moved away from an unapproved spec
# Paths are resolved first, so "..", symlinks and letter case can't slip past a rule.
# Exit 2 = block; stderr tells Claude why.
set -uo pipefail

INPUT=$(cat)
# Fail closed: without jq this hook can't read the edit, so it must not let it through.
command -v jq >/dev/null || { echo "Blocked: jq is not installed, so the guardrails can't check this edit. Ask the user to install jq." >&2; exit 2; }
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
kit_init "$(printf '%s' "$INPUT" | jq -r '.cwd // empty' 2>/dev/null)" || true   # outside git: branch and planning rules don't apply, file protection still does

FILE=$(printf '%s' "$INPUT" | jq -r '.tool_input.file_path // .tool_input.notebook_path // empty')
[ -z "$FILE" ] && exit 0
REL=$(rel_path "$FILE")
ASK="If this is really needed, ask the user (AskUserQuestion), or end your turn with a line starting NEEDS_INPUT: explaining why."
block() { echo "Blocked: $1" >&2; exit 2; }

# ---------- 1. Protected files ----------
case "$REL" in
  "${MAIN_ROOT:-/nonexistent}/.claude/agent-memory/"*) exit 0 ;;   # reviewer memory in the main checkout, written from a worktree
  /*) block "$FILE is outside the project." ;;
esac
is_secret "$REL"          && block "$REL is a secrets file. $ASK"
is_lockfile "$REL"        && block "$REL is a lock file; change dependencies through the package manager."
matches_any "$REL" '.git/*' '*/.git/*' && block "$REL is git internals."
in_other_worktree "$REL"  && block "$REL is inside another session's worktree. Work there from that session, or message it (SendMessage)."
is_guardrail "$REL"       && block "$REL is guardrail configuration; only the user changes it. $ASK"
is_protected_path "$REL"  && block "$REL is listed in PROTECTED_PATHS in .claude/quality.conf. $ASK"

# ---------- 2. Protected branch ----------
if where=$(on_protected_branch); then
  block "you are on $where. Create a branch first: git switch -c <feat|fix|refactor|spike|chore>/<short-name>"
fi

# ---------- 3. Planning gate ----------
# Approval is recorded by scripts/approve-spec.sh as a content hash; writing the word grants nothing,
# but it would mislead a human reader, so it is refused too.
if matches_any "$REL" 'specs/*.md'; then
  NEW=$(printf '%s' "$INPUT" | jq -r '[.tool_input.content, .tool_input.new_string, (.tool_input.edits[]?.new_string)] | map(select(. != null)) | join("\n")')
  printf '%s' "$NEW" | grep -qiE '^[[:space:]]*Status:[[:space:]]*approved' \
    && block "only the user approves a spec, by running scripts/approve-spec.sh in their own terminal. End your turn with NEEDS_INPUT: asking for approval."
fi
SPEC=$(active_spec)
STATUS=$(spec_status "$SPEC")

# The active-spec pointer: a new plan may start once the current spec is approved (or there is none).
if matches_any "$REL" .claude/.state/active-spec; then
  case "$STATUS" in
    draft)   block "$SPEC is still a draft. Finish it, or ask the user to drop it, before starting another plan." ;;
    missing) block "the active spec $SPEC is missing. Ask the user whether to restore it or drop the plan." ;;
  esac
  exit 0
fi
matches_any "$REL" '.claude/.state/*' '.claude/loop-logs/*' && exit 0

case "$STATUS" in
  none) exit 0 ;;
  missing) block "the active spec $SPEC is missing, so the planning gate can't tell what is approved. Ask the user to restore it or drop the plan." ;;
  approved)
    if [ "$(lower "$REL")" = "$(lower "$SPEC")" ]; then
      echo "Note: $SPEC is approved; editing it makes it a draft again, and code edits stay blocked until the user re-approves." >&2
      block "$SPEC is approved and frozen. To change it, end your turn with NEEDS_INPUT: describing the change."
    fi
    exit 0 ;;
  draft)
    may_change_during_planning "$REL" && exit 0
    block "$SPEC is not approved yet, so no code may be written. Finish the plan, then end your turn with NEEDS_INPUT: asking the user to review and approve it." ;;
esac
exit 0
