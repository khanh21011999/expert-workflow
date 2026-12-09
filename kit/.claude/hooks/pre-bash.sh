#!/usr/bin/env bash
# PreToolUse hook (Bash): closes the common shell routes around the edit guardrails.
# Pattern-based: it stops the usual routes, not a determined workaround. The Stop hook's
# backstops, the sandbox, CI and human review cover the rest. Exit 2 = block.
set -uo pipefail

INPUT=$(cat)
command -v jq >/dev/null || { echo "Blocked: jq is not installed, so the guardrails can't check this command. Ask the user to install jq." >&2; exit 2; }
CMD=$(printf '%s' "$INPUT" | jq -r '.tool_input.command // empty')
[ -z "$CMD" ] && exit 0
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
kit_init "$(printf '%s' "$INPUT" | jq -r '.cwd // empty' 2>/dev/null)" || true   # outside git: branch and planning rules don't apply, file protection still does

block() { echo "Blocked: $1 If this is really needed, ask the user (AskUserQuestion), or end your turn with a line starting NEEDS_INPUT: explaining why." >&2; exit 2; }

# ---- Spec approval is human-only ----
printf '%s' "$CMD" | grep -q 'approve-spec' && block "only the user runs scripts/approve-spec.sh, in their own terminal."
printf '%s' "$CMD" | grep -q '\.claude/\.state/approvals' && block "approval records are written only by scripts/approve-spec.sh."

# ---- Shell writes into guarded files ----
# Allowed look-alikes are removed before matching: progress notes and .env examples.
CHECK=$(printf '%s' "$CMD" | sed -E 's#specs/[^[:space:]"'"'"';|&>]*\.progress\.md##g; s#\.env\.(example|sample|template)##g')
NB='[^[:alnum:]_.-]'   # a character that can't be part of a file name
# Guarded paths, without the leading boundary (for redirect targets) and with it (anywhere in the command).
CORE="(\.claude/(settings\.json|hooks/|agents/|skills/|\.state/(baselines|checks-passed|active-spec))|scripts/(approve-spec|run-checks|quality-gate|claude-loop|pr-diff|selftest)\.sh|specs/[^[:space:]]*\.md|\.env(\.[[:alnum:]]+)?($NB|\$)|secrets/|[^[:space:]]*\.(pem|key|p12|pfx)($NB|\$))"
GUARDED="(^|$NB)$CORE"
WRITERS='(\btee\b|\bsed\b[^|;&]*([[:space:]]-[a-zA-Z]*i|--in-place)|\bperl\b[^|;&]*[[:space:]]-[a-zA-Z]*i|\b(mv|cp|rm|truncate|ln|dd|chmod|install|rsync|unlink)\b|\b(python[0-9.]*|node|ruby|php|deno|bun)\b|\bgit\b[^|;&]*\b(checkout|restore)\b)'
if printf '%s' "$CHECK" | grep -qiE ">>?[[:space:]]*[\"']?(\./)?$CORE"; then
  block "this command redirects output into a guarded file (guardrails, a spec, the planning state, or secrets)."
fi
if printf '%s' "$CHECK" | grep -qiE "$WRITERS" && printf '%s' "$CHECK" | grep -qiE "$GUARDED"; then
  # Reading a spec or the state with an interpreter is fine only if nothing in the command writes.
  block "this command may change a guarded file (guardrails, a spec, the planning state, or secrets). Use the edit tools, which check what is allowed."
fi

# ---- Git: no commits on protected branches, no force pushes, no pushes to protected branches ----
read -ra protected <<< "${PROTECTED_BRANCHES:-main master}"
if printf '%s' "$CMD" | grep -qE '\bgit\b[^|;&]*[[:space:]](commit|merge|cherry-pick|revert|am|rebase)\b'; then
  where=$(on_protected_branch) && block "you are on $where; commit on a feature branch (git switch -c feat/<name>)."
  for b in ${protected[@]+"${protected[@]}"}; do
    printf '%s' "$CMD" | grep -qE "\bgit\b[^|;&]*[[:space:]](checkout|switch)[[:space:]]+$b([[:space:]]|;|&|\$)" \
      && block "this command switches to the protected branch '$b' and commits there."
  done
fi
if printf '%s' "$CMD" | grep -qE '\bgit\b[^|;&]*[[:space:]]push\b'; then
  printf '%s' "$CMD" | grep -qE '[[:space:]](--force|--force-with-lease|--force-if-includes|-f)\b|[[:space:]]\+[^[:space:]]+|--mirror|--delete|[[:space:]]:[^[:space:]]+' \
    && block "force pushes, deleting remote branches and mirror pushes are not allowed."
  for b in ${protected[@]+"${protected[@]}"}; do
    printf '%s' "$CMD" | grep -qE "[[:space:]:]$b([[:space:]]|\$)" && block "pushing to the protected branch '$b' is not allowed; open a pull request."
  done
fi
exit 0
