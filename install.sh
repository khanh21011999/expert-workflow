#!/usr/bin/env bash
# Copies the expert-workflow kit into a project. Usually run for you by /expert-workflow:init.
#
#   ./install.sh [PROJECT_DIR] [--upgrade] [--statusline] [--sandbox] [--claude-ci]
#
#   --upgrade     replace the kit's own files (skills, agents, the two hook scripts) with this
#                 version, and remove kit files that this version no longer has
#   --statusline  show the workflow state and the next command in Claude Code's status line
#   --sandbox     turn on Claude Code's sandbox, which limits what shell commands can write
#   (both personal: written to .claude/settings.local.json, which is not committed)
#   --claude-ci   add the Claude GitHub workflows: a review on every pull request and @claude in comments
#                 (they need the ANTHROPIC_API_KEY repository secret, or the Claude GitHub app)
#
# Your files are never overwritten: AGENTS.md, .claude/rules/, the templates and the CI workflows are
# kept, and .claude/settings.json is merged. Project instructions live in AGENTS.md, which Claude Code and
# other coding agents read; a CLAUDE.md of yours gets an @AGENTS.md import so Claude Code still reads it. This script detects nothing and checks nothing: setting up
# the project's quality tools is /setup-quality's job.
set -uo pipefail

REPO=$(cd "$(dirname "$0")" && pwd -P)
KIT="$REPO/kit"
TARGET="" UPGRADE=false STATUSLINE=false SANDBOX=false CLAUDE_CI=false
for arg in "$@"; do
  case "$arg" in
    --upgrade) UPGRADE=true ;;
    --statusline) STATUSLINE=true ;;
    --sandbox) SANDBOX=true ;;
    --claude-ci) CLAUDE_CI=true ;;
    -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
    -*) echo "Unknown option: $arg" >&2; exit 1 ;;
    *) TARGET="$arg" ;;
  esac
done
die() { printf 'error: %s\n' "$*" >&2; exit 1; }
for tool in git jq; do command -v "$tool" >/dev/null || die "$tool is required. Install it and run again."; done

TARGET=$(cd "${TARGET:-.}" 2>/dev/null && pwd -P) || die "project folder not found: ${TARGET:-.}"
case "$TARGET" in "$REPO"|"$REPO"/*) die "run this against your project, not the kit repository" ;; esac
cd "$TARGET" || die "cannot enter $TARGET"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || die "$TARGET is not a git repository (run git init first)"
for f in .claude/settings.json .claude/settings.local.json; do
  [ -f "$f" ] && ! jq empty "$f" >/dev/null 2>&1 && die "$f is not valid JSON; fix it and run again (nothing was changed)"
done

# ---- settings.json: merged first, so a problem stops the install before anything changes.
# Old kit hooks and rules are replaced; yours are kept.
OLD_HOOKS='/\.claude/hooks/(lib|pre-edit|pre-bash|stop-check|format-file|prompt-context|session-start|memory-only|track-changes)\.sh'
OLD_RULES='["Edit(./.claude/quality.conf)","Edit(./scripts/approve-spec.sh)","Edit(./scripts/claude-loop.sh)","Edit(./scripts/quality-gate.sh)","Edit(./scripts/run-checks.sh)","Edit(./scripts/pr-diff.sh)","Edit(./scripts/selftest.sh)","Bash(scripts/approve-spec.sh *)","Bash(scripts/approve-spec.sh)","Bash(./scripts/approve-spec.sh *)","Bash(./scripts/approve-spec.sh)"]'
SETTINGS_NEW=$(mktemp)
{ cat .claude/settings.json 2>/dev/null || echo '{}'; } | jq -s --arg old "$OLD_HOOKS" --argjson oldrules "$OLD_RULES" '
  def uniq_list: reduce .[] as $x ([]; if index([$x]) then . else . + [$x] end);
  def kit_hook: ((.command // "") | test($old)) or ((.prompt // "") | test("^You (decide|check) whether Claude may end its turn"));
  .[0] as $mine | .[1] as $kit
  | $mine
  | .permissions.deny = (((($mine.permissions.deny // []) - $oldrules) + ($kit.permissions.deny // [])) | uniq_list)
  | .permissions.ask  = (((($mine.permissions.ask  // []) - $oldrules) + ($kit.permissions.ask  // [])) | uniq_list)
  | .hooks = (($mine.hooks // {})
              | with_entries(.value |= (map(.hooks |= map(select(kit_hook | not))) | map(select((.hooks | length) > 0))))
              | with_entries(select((.value | length) > 0)))
  | .hooks = (reduce ($kit.hooks | to_entries[]) as $e (.hooks; .[$e.key] = ((.[$e.key] // []) + $e.value)))
' - "$KIT/.claude/settings.json" > "$SETTINGS_NEW" || die "could not merge .claude/settings.json (nothing was changed)"

ADDED=() UPDATED=() REMOVED=() MERGED=()
MANIFEST=.claude/kit-manifest.txt
KIT_FILES=$(cd "$KIT" && find .claude/hooks .claude/agents .claude/skills -type f | sed 's#^\./##' | sort)

# ---- kit-owned files: added, or replaced on --upgrade
# A file at a kit path that the last install didn't put there (no manifest entry) is the team's own,
# for example their own /test skill: it is kept and reported, never overwritten.
SKIPPED=()
PREV_MANIFEST=$(cat "$MANIFEST" 2>/dev/null || true)
# Installs from before v2.0 have no manifest: on --upgrade their files at kit paths count as the kit's.
kit_owned() { if [ -n "$PREV_MANIFEST" ]; then grep -qxF "$1" <<< "$PREV_MANIFEST"; else $UPGRADE; fi; }
while IFS= read -r rel; do
  if [ ! -e "$rel" ]; then
    mkdir -p "$(dirname "$rel")" && cp "$KIT/$rel" "$rel" || die "could not write $rel"; ADDED+=("$rel")
  elif cmp -s "$KIT/$rel" "$rel"; then :
  elif ! kit_owned "$rel"; then SKIPPED+=("$rel")
  elif $UPGRADE; then
    cp "$KIT/$rel" "$rel" || die "could not write $rel"; UPDATED+=("$rel")
  fi
done <<< "$KIT_FILES"
chmod +x .claude/hooks/*.sh

# ---- on --upgrade, remove kit files this version no longer has (the manifest, plus the old guard scripts)
if $UPGRADE; then
  OLD=$( { cat "$MANIFEST" 2>/dev/null
           printf '%s\n' .claude/hooks/lib.sh .claude/hooks/pre-edit.sh .claude/hooks/pre-bash.sh .claude/hooks/stop-check.sh \
             .claude/hooks/format-file.sh .claude/hooks/prompt-context.sh .claude/hooks/memory-only.sh .claude/hooks/session-start.sh \
             scripts/approve-spec.sh scripts/run-checks.sh scripts/quality-gate.sh scripts/pr-diff.sh scripts/claude-loop.sh scripts/selftest.sh
         } | sort -u)
  while IFS= read -r rel; do
    if [ -n "$rel" ] && [ -f "$rel" ] && ! grep -qxF "$rel" <<< "$KIT_FILES"; then
      rm -f "$rel"; rmdir "$(dirname "$rel")" 2>/dev/null; REMOVED+=("$rel")
    fi
  done <<< "$OLD"
  # Skills and the workflow that earlier versions installed under names Claude Code now uses itself
  # (/plan, /review, /ship) or that it replaces (/deep-review). Removed only if they are still the kit's.
  while IFS='|' read -r rel sig; do
    if [ -f "$rel" ] && grep -q "$sig" "$rel"; then
      rm -f "$rel"; rmdir "$(dirname "$rel")" 2>/dev/null; REMOVED+=("$rel")
    fi
  done <<'LEGACY'
.claude/skills/plan/SKILL.md|^description: \(Plan a feature in plan mode\|Research the codebase and write a spec\)
.claude/skills/review/SKILL.md|^description: Independent senior review of the whole pull request by the read-only reviewer
.claude/skills/ship/SKILL.md|^description: Final checks, clean commits and a small, well-described pull request
.claude/workflows/deep-review.js|name: 'deep-review'
LEGACY
  rmdir scripts .claude/workflows 2>/dev/null || true
fi
if [ ${#SKIPPED[@]} -gt 0 ]; then grep -vxF -f <(printf '%s\n' "${SKIPPED[@]}") <<< "$KIT_FILES" > "$MANIFEST"
else printf '%s\n' "$KIT_FILES" > "$MANIFEST"; fi

# ---- project-owned files: added only when missing
CI_FILES=".github/workflows/quality.yml"
$CLAUDE_CI && CI_FILES="$CI_FILES .github/workflows/claude.yml .github/workflows/claude-review.yml"
# shellcheck disable=SC2086  # word splitting of the file lists is intended
for rel in $(cd "$KIT" && ls .claude/rules/*.md) specs/TEMPLATE.md docs/adr/TEMPLATE.md $CI_FILES; do
  [ -e "$rel" ] || { mkdir -p "$(dirname "$rel")" && cp "$KIT/$rel" "$rel" && ADDED+=("$rel"); }
done
touch .claude/.gitignore
while IFS= read -r line; do
  grep -qxF "$line" .claude/.gitignore || { echo "$line" >> .claude/.gitignore; MERGED+=(".claude/.gitignore ($line)"); }
done < "$KIT/.claude/.gitignore"
grep -qxF 'specs/*.progress.md' .gitignore 2>/dev/null \
  || { printf '\n# Claude workflow kit: working notes\nspecs/*.progress.md\n' >> .gitignore; MERGED+=(".gitignore"); }

# ---- AGENTS.md: the project's instructions, shared by every coding agent
# A CLAUDE.md that an earlier version of the kit created becomes AGENTS.md (same content, new name).
if [ ! -f AGENTS.md ] && [ -f CLAUDE.md ] && grep -q '^# How to work here' CLAUDE.md && grep -q 'engineering-standards' CLAUDE.md; then
  if git ls-files --error-unmatch CLAUDE.md >/dev/null 2>&1; then git mv CLAUDE.md AGENTS.md; else mv CLAUDE.md AGENTS.md; fi
  sed -i.bak 's/CLAUDE\.md/AGENTS.md/g' AGENTS.md && rm -f AGENTS.md.bak
  MERGED+=("CLAUDE.md moved to AGENTS.md")
fi
if [ ! -f AGENTS.md ]; then cp "$KIT/AGENTS.md" AGENTS.md; ADDED+=("AGENTS.md")
elif ! grep -q '^# How to work here' AGENTS.md; then
  { echo; sed -n '/^# How to work here/,/^# Gotchas/p' "$KIT/AGENTS.md" | sed '$d'; } >> AGENTS.md
  MERGED+=("AGENTS.md (added: How to work here, Definition of done)")
fi
# Claude Code reads AGENTS.md only when there is no CLAUDE.md; next to one, CLAUDE.md must import it.
if [ -f CLAUDE.md ] && ! grep -qE '^@(\./)?AGENTS\.md[[:space:]]*$' CLAUDE.md; then
  printf '\n# Project instructions shared with other coding agents\n@AGENTS.md\n' >> CLAUDE.md
  MERGED+=("CLAUDE.md (imports AGENTS.md)")
fi

# ---- settings.json: apply the merge computed above
mkdir -p .claude
if cmp -s "$SETTINGS_NEW" .claude/settings.json 2>/dev/null; then rm -f "$SETTINGS_NEW"
else mv "$SETTINGS_NEW" .claude/settings.json; MERGED+=(".claude/settings.json"); fi

# ---- personal options: .claude/settings.local.json (git-ignored)
personal() { # jq-filter description
  local f=.claude/settings.local.json tmp
  [ -f "$f" ] || echo '{}' > "$f"
  tmp=$(mktemp); jq "$1" "$f" > "$tmp" && mv "$tmp" "$f" && MERGED+=("$f ($2)")
}
if $STATUSLINE; then
  if jq -e '.statusLine' .claude/settings.local.json >/dev/null 2>&1; then MERGED+=("status line: kept the one you have")
  else personal '.statusLine = {type: "command", command: "\"${CLAUDE_PROJECT_DIR:-.}\"/.claude/hooks/statusline.sh"}' "status line"; fi
fi
$SANDBOX && personal '.sandbox.enabled = true' "sandbox"

# ---- report
echo "Installed the workflow kit into $TARGET"
[ ${#ADDED[@]} -gt 0 ] && echo "Added ${#ADDED[@]} files."
[ ${#UPDATED[@]} -gt 0 ] && echo "Updated: ${UPDATED[*]}"
[ ${#REMOVED[@]} -gt 0 ] && echo "Removed (no longer part of the kit): ${REMOVED[*]}"
[ ${#MERGED[@]} -gt 0 ] && echo "Merged: ${MERGED[*]}"
[ ${#SKIPPED[@]} -gt 0 ] && echo "Kept your own files (the kit has a file with the same name; rename yours to use the kit's): ${SKIPPED[*]}"
[ -f .claude/quality.conf ] && echo "Note: .claude/quality.conf is no longer used. /expert-workflow:init moves its commands into AGENTS.md; then delete it."
$CLAUDE_CI && [ -f .github/workflows/claude-review.yml ] && echo "Claude on GitHub needs the ANTHROPIC_API_KEY repository secret (Settings > Secrets and variables > Actions), or run /install-github-app in Claude Code."
echo "Next: restart Claude Code in this project, then run /setup-quality (or let /expert-workflow:init do it)."
