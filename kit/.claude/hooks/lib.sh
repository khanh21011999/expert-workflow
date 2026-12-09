#!/usr/bin/env bash
# Shared helpers for the hooks and scripts. Sourced, never run directly.
# Keeps path handling, spec status and branch rules in one place so every guard agrees.

# Empty tree object: the baseline for a repository with no commits yet.
EMPTY_TREE=4b825dc642cb6eb9a060e54bf8d69288fbee4904

# kit_init [CWD]: cd to the checkout Claude is working in, load quality.conf, set STATE and APPROVALS.
# Returns 1 outside a git repository.
# CWD is the hook input's "cwd". A background session, an isolated subagent or a session that entered a
# worktree edits a linked worktree of this repository while CLAUDE_PROJECT_DIR still names the main
# checkout; the rules must apply to the worktree being edited, so CWD wins when it is part of the same
# repository. Approvals are shared by all worktrees (they record content hashes, so sharing is safe);
# the active spec, baselines and check cache belong to each worktree.
kit_init() {
  ROOT="${CLAUDE_PROJECT_DIR:-$PWD}"
  ROOT=$(cd "$ROOT" 2>/dev/null && pwd -P) || return 1
  if [ -n "${1:-}" ] && [ -d "$1" ]; then
    local top mine theirs
    top=$(cd "$1" && git rev-parse --show-toplevel 2>/dev/null) && top=$(cd "$top" && pwd -P)
    if [ -n "$top" ] && [ "$top" != "$ROOT" ]; then
      mine=$(common_dir "$ROOT"); theirs=$(common_dir "$top")
      [ -n "$theirs" ] && [ "$theirs" = "$mine" ] && ROOT="$top"
    fi
  fi
  cd "$ROOT" 2>/dev/null || return 1
  STATE=.claude/.state
  # shellcheck disable=SC2034  # defaults read by the scripts that source this file
  PROTECTED_BRANCHES="main master" PROTECTED_PATHS="" TEST_GLOBS="" BASE_BRANCH=main
  # shellcheck disable=SC1091
  [ -f .claude/quality.conf ] && . .claude/quality.conf
  MAIN_ROOT="$ROOT" APPROVALS="$ROOT/.claude/.state/approvals"
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || return 1
  local common; common=$(common_dir "$ROOT")
  [ "$(basename "$common")" = ".git" ] && MAIN_ROOT=$(dirname "$common")
  APPROVALS="$MAIN_ROOT/.claude/.state/approvals"
  return 0
}

# common_dir DIR: the repository's shared .git directory (the same for every worktree), physical path.
common_dir() {
  local d; d=$(cd "$1" 2>/dev/null && git rev-parse --git-common-dir 2>/dev/null) || return 0
  (cd "$1" && cd "$d" 2>/dev/null && pwd -P)
}

# in_other_worktree REL: true for files inside a worktree Claude Code made for another session.
in_other_worktree() { matches_any "$1" '.claude/worktrees/*'; }

# lower STRING: lowercase (bash 3.2 compatible).
lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }

# rel_path PATH: repo-relative path with ".", ".." and symlinked folders resolved, so
# "src/../.claude/hooks/x" or a symlink into a guarded folder can't slip past a pattern.
rel_path() {
  local p="$1" dir base out
  p="${p//\\//}"
  case "$p" in /*) ;; *) p="$ROOT/$p" ;; esac
  # Resolve the deepest existing folder physically (follows symlinks), then re-append the rest.
  dir=$(dirname "$p"); base=$(basename "$p")
  local tail=""
  while [ ! -d "$dir" ] && [ "$dir" != "/" ]; do
    tail="$(basename "$dir")/$tail"; dir=$(dirname "$dir")
  done
  dir=$(cd "$dir" 2>/dev/null && pwd -P) || dir="/"
  out="$dir/$tail$base"
  # A symlinked file resolves to its target.
  if [ -L "$out" ]; then
    local target; target=$(readlink "$out")
    case "$target" in /*) out="$target" ;; *) out="$(dirname "$out")/$target" ;; esac
    rel_path "$out"; return
  fi
  # Collapse any remaining "." and ".." lexically (parts of the path that don't exist yet).
  local IFS=/ part; local -a parts=() stack=()
  read -ra parts <<< "$out"
  for part in ${parts[@]+"${parts[@]}"}; do
    case "$part" in
      ''|.) ;;
      ..) [ ${#stack[@]} -gt 0 ] && unset 'stack[${#stack[@]}-1]' && stack=(${stack[@]+"${stack[@]}"}) ;;
      *) stack+=("$part") ;;
    esac
  done
  out="/${stack[*]}"
  case "$out" in
    "$ROOT") echo "." ;;
    "$ROOT"/*) echo "${out#"$ROOT"/}" ;;
    *) echo "$out" ;;   # outside the project: returned absolute
  esac
}

# matches_any PATH GLOB...: true if PATH matches any glob (* crosses folders). Case-insensitive.
matches_any() {
  local f g; f=$(lower "$1"); shift
  for g in "$@"; do
    # shellcheck disable=SC2053  # glob match is intended
    [[ "$f" == $(lower "$g") ]] && return 0
  done
  return 1
}

# is_guardrail REL: the kit's own enforcement files, which only the user changes.
is_guardrail() {
  matches_any "$1" .claude/settings.json '.claude/hooks/*' '.claude/agents/*' '.claude/skills/*' '.claude/workflows/*' \
    scripts/approve-spec.sh scripts/claude-loop.sh scripts/selftest.sh \
    scripts/quality-gate.sh scripts/run-checks.sh scripts/pr-diff.sh \
    .claude/.state/approvals '.claude/.state/baselines/*' .claude/.state/checks-passed
}

# is_secret REL: secret files (examples and templates are fine).
is_secret() {
  local b; b=$(lower "$(basename "$1")")
  case "$b" in .env.example|.env.sample|.env.template) return 1 ;; esac
  case "$b" in .env|.env.*|*.pem|*.key|*.p12|*.pfx|id_rsa|id_ed25519) return 0 ;; esac
  matches_any "$1" 'secrets/*' '*/secrets/*'
}

# is_lockfile REL
is_lockfile() {
  case "$(basename "$1")" in
    package-lock.json|pnpm-lock.yaml|yarn.lock|bun.lockb|bun.lock|poetry.lock|uv.lock|Pipfile.lock|Cargo.lock|go.sum|composer.lock|Gemfile.lock) return 0 ;;
  esac
  return 1
}

# is_protected_path REL: PROTECTED_PATHS from quality.conf.
is_protected_path() {
  local -a globs=()
  read -ra globs <<< "${PROTECTED_PATHS:-}"   # read -a: no filename expansion
  [ ${#globs[@]} -gt 0 ] && matches_any "$1" "${globs[@]}"
}

# current_branch: branch name, or "" for detached HEAD.
current_branch() { git branch --show-current 2>/dev/null; }

# on_protected_branch: true (and prints the branch) on a protected branch or detached HEAD.
on_protected_branch() {
  local b cur; cur=$(current_branch)
  if [ -z "$cur" ] && git rev-parse -q --verify HEAD >/dev/null 2>&1; then echo "detached HEAD"; return 0; fi
  local -a list=(); read -ra list <<< "${PROTECTED_BRANCHES:-main master}"
  for b in ${list[@]+"${list[@]}"}; do
    [ "$cur" = "$b" ] && { echo "$b"; return 0; }
  done
  return 1
}

# active_spec: path of the active spec, or "".
active_spec() { [ -f "$STATE/active-spec" ] && head -n 1 "$STATE/active-spec" | tr -d '\r'; return 0; }

# spec_status [SPEC]: none | draft | approved | missing.
# A spec is approved only if its exact current content was approved by scripts/approve-spec.sh,
# which records the content hash. Any later change, by anyone, makes it a draft again.
spec_status() {
  local spec="${1:-$(active_spec)}"
  [ -z "$spec" ] && { echo none; return; }
  [ -f "$spec" ] || { echo missing; return; }
  local h; h=$(git hash-object "$spec" 2>/dev/null)
  if [ -n "$h" ] && grep -qxF "$h" "$APPROVALS" 2>/dev/null; then echo approved; else echo draft; fi
}

# baseline_file: where this branch's baseline is stored.
baseline_file() {
  local b; b=$(current_branch); [ -z "$b" ] && b="detached"
  echo "$STATE/baselines/$(printf '%s' "$b" | tr -c 'A-Za-z0-9._-' '_')"
}

# ensure_baseline: record the working tree as this branch's baseline, once per branch.
ensure_baseline() {
  local f; f=$(baseline_file)
  [ -s "$f" ] && return 0
  mkdir -p "$(dirname "$f")"
  local snap; snap=$(git stash create 2>/dev/null)
  [ -z "$snap" ] && snap=$(git rev-parse -q --verify HEAD 2>/dev/null)
  [ -z "$snap" ] && snap=$EMPTY_TREE
  echo "$snap" > "$f"
  git update-ref "refs/claude/baselines/$(basename "$f")" "$snap" 2>/dev/null || true   # keep it from git gc
  git ls-files --others --exclude-standard > "$f.untracked"
}

# baseline: this branch's baseline commit (or the empty tree).
baseline() {
  local f; f=$(baseline_file)
  if [ -s "$f" ]; then cat "$f"
  else git rev-parse -q --verify HEAD 2>/dev/null || echo "$EMPTY_TREE"; fi
}

# may_change_during_planning REL: files that may change while a spec is a draft.
may_change_during_planning() {
  matches_any "$1" 'specs/*.md' 'docs/adr/*' 'docs/spikes/*' '.claude/.state/*' '.claude/loop-logs/*' \
    '.claude/agent-memory/*' '.claude/agent-memory-local/*'
}
