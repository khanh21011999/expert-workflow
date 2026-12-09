#!/usr/bin/env bash
# Status line (opt-in: install.sh --statusline): where you are in the workflow and what to type next,
# so nobody has to remember the commands. Reads files only; prints one line.
set -uo pipefail

INPUT=$(cat)
dir=$(printf '%s' "$INPUT" | jq -r '.workspace.current_dir // .cwd // empty' 2>/dev/null)
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
kit_init "$dir" || { echo "not a git repository"; exit 0; }

branch=$(current_branch); [ -z "$branch" ] && branch="detached"
spec=$(active_spec); status=$(spec_status "$spec")
if [ -z "${CHECK_COMMANDS:-}" ] || [ "${SETUP_VERIFIED:-}" != "yes" ]; then next="/setup-quality"
elif on_protected_branch >/dev/null; then next="/do <what you want>"
else
  case "$status" in
    draft)    next="approve: scripts/approve-spec.sh $spec" ;;
    missing)  next="/do (active spec is missing)" ;;
    approved) next="/do build it  ·  /do ship it" ;;
    *)        next="/do <what you want>" ;;
  esac
fi
line="⎇ $branch"
[ -n "$spec" ] && line="$line · spec $(basename "$spec" .md): $status"
echo "$line · next: $next"
