#!/usr/bin/env bash
# Status line (opt-in at setup): where you are in the workflow and what to type next, so nobody has
# to remember the commands. Reads files only and prints one line.
set -uo pipefail

dir=$(jq -r '.workspace.current_dir // .cwd // empty' 2>/dev/null)
cd "${dir:-${CLAUDE_PROJECT_DIR:-.}}" 2>/dev/null || exit 0
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "not a git repository"; exit 0; }
cd "$(git rev-parse --show-toplevel)" || exit 0

branch=$(git branch --show-current 2>/dev/null); branch=${branch:-detached}
base=$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null); base=${base#origin/}; base=${base:-main}
line="⎇ $branch"

changed=$(.claude/hooks/track-changes.sh files 2>/dev/null | wc -l | tr -d ' ')
[ "${changed:-0}" -gt 0 ] && line="$line · $changed changed this session"

spec=$(head -n 1 .claude/.state/active-spec 2>/dev/null)
status=""
if [ -n "$spec" ] && [ -f "$spec" ]; then
  status=$(grep -m1 -i '^Status:' "$spec" | sed -E 's/^Status:[[:space:]]*//I; s/[[:space:]].*//' | tr '[:upper:]' '[:lower:]')
  line="$line · spec $(basename "$spec" .md): ${status:-unknown}"
fi

if grep -q '<FILL: command' CLAUDE.md 2>/dev/null; then next="/setup-quality"
elif [ "$branch" = "$base" ] || [ "$branch" = detached ]; then next="/do <what you want>"
elif [ "$status" = approved ]; then next="/do build it  ·  /do ship it"
elif [ "${changed:-0}" -gt 0 ]; then next="/spec-review  ·  /do ship it"
else next="/do <what you want>"; fi
echo "$line · next: $next"
