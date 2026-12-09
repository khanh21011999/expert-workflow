#!/usr/bin/env bash
# The project's own checks (typecheck, lint, tests), as configured in .claude/quality.conf.
# Used by the Stop hook (fast) and by /ship and CI (--full), so local and CI run the same thing.
#   scripts/run-checks.sh          CHECK_COMMANDS
#   scripts/run-checks.sh --full   FULL_CHECK_COMMANDS (falls back to CHECK_COMMANDS)
# Exit 0 = pass, 1 = a check failed, 3 = not configured yet (run /setup-quality).
set -uo pipefail

ROOT=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
cd "$ROOT" || exit 1
CHECK_COMMANDS="" FULL_CHECK_COMMANDS=""
[ -f .claude/quality.conf ] && . .claude/quality.conf
export CI=true   # keeps test runners out of watch mode

COMMANDS="$CHECK_COMMANDS"
[ "${1:-}" = "--full" ] && [ -n "$FULL_CHECK_COMMANDS" ] && COMMANDS="$FULL_CHECK_COMMANDS"

if [ -z "$COMMANDS" ]; then
  echo "No checks configured: CHECK_COMMANDS in .claude/quality.conf is empty. Run /setup-quality."
  exit 3
fi

FAILED=()
while IFS= read -r cmd; do
  [[ -z "$cmd" || "$cmd" == \#* ]] && continue
  echo "\$ $cmd"
  bash -c "$cmd" 2>&1 || FAILED+=("$cmd")
done <<< "$COMMANDS"

if [ ${#FAILED[@]} -gt 0 ]; then
  echo
  echo "FAILED:"
  printf '  %s\n' "${FAILED[@]}"
  exit 1
fi
exit 0
