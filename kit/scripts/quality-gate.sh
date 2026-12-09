#!/usr/bin/env bash
# Quality gate: the checks a careful team runs before merging. The commands come from
# .claude/quality.conf (filled per project by /setup-quality); PR size and docs are built in.
#
#   scripts/quality-gate.sh          fast mode (during /feature): architecture, duplication,
#                                    secrets in changed files, PR size, docs
#   scripts/quality-gate.sh --full   full mode (/ship and CI): adds the full checks, dependency audit,
#                                    changed-line coverage; REQUIRED_CHECKS must be configured
# Exit 0 = pass, 1 = a check failed.
set -uo pipefail

MODE=fast
[ "${1:-}" = "--full" ] && MODE=full

ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "Run inside a git repository." >&2; exit 1; }
export CLAUDE_PROJECT_DIR="$ROOT"
PR_MAX_LINES=400 PUBLIC_API_GLOBS="" DOCS_GLOBS="" REQUIRED_CHECKS=""
ARCHITECTURE_COMMAND="" DUPLICATION_COMMAND="" SECRETS_COMMAND="" AUDIT_COMMAND="" COVERAGE_COMMAND=""
# shellcheck source=../.claude/hooks/lib.sh
. "$ROOT/.claude/hooks/lib.sh"
kit_init

RESULTS=()
FAILED=0
case "$(current_branch)" in
  spike/*) echo "Quality gate: spike/ branches hold throwaway prototypes and are never shipped. Start the real work from /plan."; exit 1 ;;
esac
LOG=$(mktemp)
pass() { RESULTS+=("pass     $1"); }
fail() { RESULTS+=("FAIL     $1: $2"); FAILED=1; }
skip() {
  if [ "$MODE" = full ] && [[ " $REQUIRED_CHECKS " == *" $1 "* ]]; then
    RESULTS+=("FAIL     $1: required in full mode but $2"); FAILED=1
  else
    RESULTS+=("skipped  $1: $2")
  fi
}
# Changes on this branch: committed since the merge base, plus uncommitted and new files.
if git rev-parse --verify -q "origin/$BASE_BRANCH" >/dev/null; then BASE_REF="origin/$BASE_BRANCH"
elif git rev-parse --verify -q "$BASE_BRANCH" >/dev/null; then BASE_REF="$BASE_BRANCH"
else BASE_REF=""; fi
MERGE_BASE=""
[ -n "$BASE_REF" ] && MERGE_BASE=$(git merge-base HEAD "$BASE_REF" 2>/dev/null || true)
CHANGED=$( { git diff --name-only "${MERGE_BASE:-HEAD}" 2>/dev/null; git ls-files --others --exclude-standard; } \
  | sort -u | grep -v '^\.claude/\.state/' | grep -v '^$' || true)
export BASE_REF MERGE_BASE BASE_BRANCH

# Runs a configured command: $1 = check name, $2 = command, $3 = failure message.
check() {
  local name="$1" cmd="$2" msg="$3"
  if [ -z "$cmd" ]; then skip "$name" "no command configured in quality.conf (run /setup-quality)"; return; fi
  echo "\$ $cmd" >>"$LOG"
  if bash -c "$cmd" >>"$LOG" 2>&1; then pass "$name"; else fail "$name" "$msg"; fi
}

# ---------- full project checks (full mode) ----------
if [ "$MODE" = full ]; then
  scripts/run-checks.sh --full >>"$LOG" 2>&1
  case $? in
    0) pass checks ;;
    3) fail checks "CHECK_COMMANDS not configured (run /setup-quality)" ;;
    *) fail checks "typecheck, lint or tests failed" ;;
  esac
fi

check architecture "$ARCHITECTURE_COMMAND" "forbidden imports between layers"
check duplication "$DUPLICATION_COMMAND" "duplicated code above the threshold"

# ---------- secrets: changed files in fast mode, whole repo in full mode ----------
if [ -z "$SECRETS_COMMAND" ]; then
  skip secrets "no command configured in quality.conf (run /setup-quality)"
elif [[ "$SECRETS_COMMAND" == *"{files}"* ]]; then
  if [ "$MODE" = full ]; then files="."
  else files=$(printf '%s\n' "$CHANGED" | while IFS= read -r f; do [ -f "$f" ] && printf '%q ' "$f"; done); fi
  if [ -z "$files" ]; then pass secrets
  else check secrets "${SECRETS_COMMAND//\{files\}/$files}" "possible secret found"; fi
else
  check secrets "$SECRETS_COMMAND" "possible secret found"
fi

if [ "$MODE" = full ]; then
  check audit "$AUDIT_COMMAND" "known vulnerabilities in dependencies"
  check coverage "$COVERAGE_COMMAND" "changed lines are not covered enough by tests"
fi

# ---------- pull request size (built in) ----------
if [ -n "$MERGE_BASE" ]; then
  LOCKS='(package-lock\.json|pnpm-lock\.yaml|yarn\.lock|bun\.lockb?|poetry\.lock|uv\.lock|Pipfile\.lock|Cargo\.lock|go\.sum|composer\.lock|Gemfile\.lock)$'
  tracked=$(git diff --numstat "$MERGE_BASE" | grep -vE "$LOCKS" | grep -vE '\.progress\.md$' | awk '$1 != "-" {s += $1 + $2} END {print s + 0}')
  untracked=$(git ls-files --others --exclude-standard | grep -vE "$LOCKS" | grep -v '^\.claude/' | grep -vE '\.progress\.md$' \
    | while IFS= read -r f; do [ -f "$f" ] && wc -l < "$f"; done | awk '{s += $1} END {print s + 0}')
  size=$((tracked + untracked))
  if [ "$size" -le "$PR_MAX_LINES" ]; then pass "pr-size ($size of $PR_MAX_LINES lines)"
  else fail pr-size "$size changed lines (limit $PR_MAX_LINES): split into smaller PRs"; fi
else
  skip pr-size "base branch $BASE_BRANCH not found"
fi

# ---------- docs change with public API changes (built in) ----------
if [ -z "$PUBLIC_API_GLOBS" ]; then
  skip docs "PUBLIC_API_GLOBS not set in quality.conf"
else
  read -ra api_globs <<< "$PUBLIC_API_GLOBS"   # read -a: no filename expansion
  read -ra doc_globs <<< "$DOCS_GLOBS"
  api_changed=""; docs_changed=false
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    [ ${#doc_globs[@]} -gt 0 ] && matches_any "$f" "${doc_globs[@]}" && docs_changed=true
    matches_any "$f" "${api_globs[@]}" && api_changed="$api_changed $f"
  done <<< "$CHANGED"
  if [ -n "$api_changed" ] && ! $docs_changed; then fail docs "public API changed ($api_changed ) but no docs, README or CHANGELOG changed"
  else pass docs; fi
fi

# ---------- report ----------
echo "Quality gate ($MODE mode)"
printf '  %s\n' "${RESULTS[@]}"
if [ "$FAILED" -ne 0 ]; then
  echo
  echo "Tool output (last 60 lines):"
  tail -n 60 "$LOG"
fi
rm -f "$LOG"
exit "$FAILED"
