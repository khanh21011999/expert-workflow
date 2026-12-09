#!/usr/bin/env bash
# Tracks the files Claude changes during a session. The only script in the kit: it judges nothing and
# blocks nothing; reviewers and the status line use it to see exactly what changed.
#
#   track-changes.sh start    SessionStart hook: remembers where this session began (reads the hook JSON)
#   track-changes.sh files    files changed since the session began: committed or not, and new files
#   track-changes.sh diff     the session's changes as one diff
#   track-changes.sh branch   the whole branch, as its pull request will show it (since it left the base branch)
#   track-changes.sh size     how many lines that pull request changes, lock and minified files not counted
#
# The diffs leave out lock files and minified or source-map files (they bury the real change); a note
# names the ones that changed. Set CLAUDE_TRACK_SESSION to pick a session; otherwise the latest is used.
#
# Snapshots are kept in .claude/.state/sessions/ (git-ignored) and under refs/claude/sessions/, so git
# doesn't garbage-collect them. The 30 most recent sessions are kept.
set -uo pipefail

MODE="${1:-files}"
INPUT=""
[ "$MODE" = start ] && INPUT=$(cat)

# Work in the checkout the session uses: the hook's cwd (a worktree, for background sessions), else the project.
dir=""
[ -n "$INPUT" ] && command -v jq >/dev/null && dir=$(printf '%s' "$INPUT" | jq -r '.cwd // empty' 2>/dev/null)
cd "${dir:-${CLAUDE_PROJECT_DIR:-.}}" 2>/dev/null || exit 0
if ! ROOT=$(git rev-parse --show-toplevel 2>/dev/null); then
  [ "$MODE" = start ] && exit 0
  echo "Not inside a git repository." >&2; exit 1
fi
cd "$ROOT" || exit 1
STATE=.claude/.state/sessions
EMPTY_TREE=4b825dc642cb6eb9a060e54bf8d69288fbee4904
EXCLUDE=(':(exclude).claude/.state' ':(exclude).claude/agent-memory*' ':(exclude)*.progress.md')
NOISE='(^|/|[[:space:]])(package-lock\.json|npm-shrinkwrap\.json|pnpm-lock\.yaml|yarn\.lock|bun\.lockb?|poetry\.lock|uv\.lock|Pipfile\.lock|Cargo\.lock|go\.sum|composer\.lock|Gemfile\.lock|[^/]*\.min\.(js|css)|[^/]*\.map)$'
NOISE_SPECS=(':(glob,exclude)**/package-lock.json' ':(glob,exclude)**/npm-shrinkwrap.json' ':(glob,exclude)**/pnpm-lock.yaml'
  ':(glob,exclude)**/yarn.lock' ':(glob,exclude)**/bun.lock' ':(glob,exclude)**/bun.lockb' ':(glob,exclude)**/poetry.lock'
  ':(glob,exclude)**/uv.lock' ':(glob,exclude)**/Pipfile.lock' ':(glob,exclude)**/Cargo.lock' ':(glob,exclude)**/go.sum'
  ':(glob,exclude)**/composer.lock' ':(glob,exclude)**/Gemfile.lock' ':(glob,exclude)**/*.min.js' ':(glob,exclude)**/*.min.css'
  ':(glob,exclude)**/*.map')

# new_files LIST_FILE: untracked files that are not in LIST_FILE (or all of them without one).
new_files() {
  git ls-files --others --exclude-standard | grep -v '^\.claude/' | grep -v '\.progress\.md$' \
    | { if [ -s "${1:-}" ]; then grep -vxF -f "$1" || true; else cat; fi; }
}
show_new() { while IFS= read -r f; do [ -n "$f" ] && git diff --no-index -- /dev/null "$f"; done; return 0; }
# noise_note FILE_LIST: one line naming lock and minified files that changed but aren't shown.
noise_note() {
  local n; n=$(grep -E "$NOISE" | tr '\n' ' ' | sed 's/ $//')
  [ -n "$n" ] && printf '\n# Not shown (lock, minified or source-map files that changed): %s\n' "$n"
  return 0
}

# The base branch: what origin/HEAD points to, else a local main or master.
base_ref() {
  local r; r=$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null)
  [ -n "$r" ] && { echo "$r"; return; }
  for r in origin/main origin/master main master; do git rev-parse -q --verify "$r" >/dev/null && { echo "$r"; return; }; done
}

# load_session: sets SESSION_ID and SESSION_BASE for this session (or the latest one), or exits.
load_session() {
  SESSION_ID=$(printf '%s' "${CLAUDE_TRACK_SESSION:-}" | tr -cd 'A-Za-z0-9-')
  [ -z "$SESSION_ID" ] && SESSION_ID=$(cat "$STATE/latest" 2>/dev/null)
  if [ -z "$SESSION_ID" ] || [ ! -s "$STATE/$SESSION_ID.base" ]; then
    echo "No session snapshot yet: one is taken when a Claude Code session starts in this project." >&2; exit 1
  fi
  SESSION_BASE=$(cat "$STATE/$SESSION_ID.base")
}

case "$MODE" in
  start)
    id=$(printf '%s' "$INPUT" | jq -r '.session_id // empty' 2>/dev/null | tr -cd 'A-Za-z0-9-')
    id=${id:-manual}
    mkdir -p "$STATE"
    # A resumed, cleared or compacted session keeps the snapshot from when it first started.
    if [ ! -s "$STATE/$id.base" ]; then
      snap=$(git stash create 2>/dev/null)
      [ -z "$snap" ] && snap=$(git rev-parse -q --verify HEAD 2>/dev/null)
      [ -z "$snap" ] && snap=$EMPTY_TREE
      echo "$snap" > "$STATE/$id.base"
      new_files > "$STATE/$id.untracked"
      [ "$snap" != "$EMPTY_TREE" ] && git update-ref "refs/claude/sessions/$id" "$snap" 2>/dev/null
    fi
    echo "$id" > "$STATE/latest"
    [ -n "${CLAUDE_ENV_FILE:-}" ] && echo "export CLAUDE_TRACK_SESSION=$id" >> "$CLAUDE_ENV_FILE"
    # Keep the 30 most recent sessions.
    # shellcheck disable=SC2012  # names are generated above: no spaces or newlines
    ls -t "$STATE"/*.base 2>/dev/null | tail -n +31 | while IFS= read -r f; do
      old=$(basename "$f" .base); rm -f "$STATE/$old.base" "$STATE/$old.untracked"
      git update-ref -d "refs/claude/sessions/$old" 2>/dev/null
    done
    # A few lines of context for Claude.
    branch=$(git branch --show-current 2>/dev/null)
    echo "This session's changes are tracked: .claude/hooks/track-changes.sh files | diff | branch."
    base=$(base_ref); base=${base#origin/}
    if [ -z "$branch" ]; then echo "HEAD is detached: create a branch before changing files."
    elif [ "$branch" = "$base" ]; then echo "You are on $branch, the base branch: create a branch before changing files."; fi
    spec=$(head -n 1 .claude/.state/active-spec 2>/dev/null)
    if [ -n "$spec" ] && [ -f "$spec" ]; then
      echo "Active spec: $spec ($(grep -m1 -i '^Status:' "$spec" || echo 'Status: unknown')). Read it, and its progress notes if any, before working."
    fi
    exit 0 ;;
  files)
    load_session
    { git diff --name-only --no-renames "$SESSION_BASE" -- . "${EXCLUDE[@]}"; new_files "$STATE/$SESSION_ID.untracked"; } | grep -v '^$' | sort -u
    ;;
  diff)
    load_session
    git diff --no-renames "$SESSION_BASE" -- . "${EXCLUDE[@]}" "${NOISE_SPECS[@]}"
    new_files "$STATE/$SESSION_ID.untracked" | grep -vE "$NOISE" | show_new
    { git diff --name-only --no-renames "$SESSION_BASE" -- . "${EXCLUDE[@]}"; new_files "$STATE/$SESSION_ID.untracked"; } | noise_note
    ;;
  branch|size)
    ref=$(base_ref)
    [ -z "$ref" ] && { echo "No base branch found (origin/HEAD, main or master)." >&2; exit 1; }
    mb=$(git merge-base HEAD "$ref") || { echo "This branch shares no history with $ref." >&2; exit 1; }
    # Files that were already untracked when the session began are the user's, not part of the work.
    untracked_list=""
    id=$(printf '%s' "${CLAUDE_TRACK_SESSION:-$(cat "$STATE/latest" 2>/dev/null)}" | tr -cd 'A-Za-z0-9-')
    [ -n "$id" ] && untracked_list="$STATE/$id.untracked"
    if [ "$MODE" = branch ]; then
      git diff --no-renames "$mb" -- . "${EXCLUDE[@]}" "${NOISE_SPECS[@]}"
      new_files "$untracked_list" | grep -vE "$NOISE" | show_new
      { git diff --name-only --no-renames "$mb" -- . "${EXCLUDE[@]}"; new_files "$untracked_list"; } | noise_note
    else
      { git diff --numstat --no-renames "$mb" -- . "${EXCLUDE[@]}" | grep -vE "$NOISE" | awk '$1 != "-" {print $1 + $2}'
        new_files "$untracked_list" | grep -vE "$NOISE" | while IFS= read -r f; do [ -f "$f" ] && wc -l < "$f"; done
      } | awk '{s += $1} END {print s + 0}'
    fi
    ;;
  *)
    echo "Usage: track-changes.sh start | files | diff | branch | size" >&2; exit 2 ;;
esac
exit 0
