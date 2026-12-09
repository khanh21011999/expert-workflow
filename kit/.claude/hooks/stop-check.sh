#!/usr/bin/env bash
# Stop hook: Claude cannot finish its turn while its work on this branch breaks the rules:
#   - code written during planning, or on a protected branch (by any route, including the shell)
#   - checks not configured, or scripts/run-checks.sh failing
#   - slop in lines added on this branch, or tests weakened or deleted
# Claude may always stop to ask: a final message with a line starting "NEEDS_INPUT:" passes.
# Spike branches (throwaway prototypes) are exempt. Exit 2 = block; stderr goes back to Claude.
set -uo pipefail

INPUT=$(cat)
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
kit_init "$(printf '%s' "$INPUT" | jq -r '.cwd // empty' 2>/dev/null)" || exit 0

case "$(current_branch)" in spike/*) exit 0 ;; esac

LAST=$(printf '%s' "$INPUT" | jq -r '.last_assistant_message // empty' 2>/dev/null)
printf '%s' "$LAST" | grep -qE '^[[:space:]]*NEEDS_INPUT:' && exit 0

# ---------- What changed on this branch (since its baseline, excluding your own earlier work) ----------
BASE=$(baseline)
UNTRACKED_AT_START="$(baseline_file).untracked"
NEW_UNTRACKED=$(git ls-files --others --exclude-standard | { if [ -f "$UNTRACKED_AT_START" ]; then grep -vxF -f "$UNTRACKED_AT_START" || true; else cat; fi; })
ALL_CHANGED=$( { git diff --name-only --no-renames "$BASE" 2>/dev/null; printf '%s\n' "$NEW_UNTRACKED"; } \
  | grep -v '^\.claude/\.state/' | grep -v '^\.claude/loop-logs/' | grep -v '^\.claude/agent-memory' | grep -v '^$' | sort -u || true)
[ -z "$ALL_CHANGED" ] && exit 0

block() { { echo "You are not done yet."; echo; printf '%s\n' "$@"; } >&2; exit 2; }

# ---------- Backstops for writes that went around the edit hooks ----------
case "$(spec_status)" in
  draft|missing)
    outside=$(printf '%s\n' "$ALL_CHANGED" | while IFS= read -r f; do may_change_during_planning "$f" || echo "$f"; done)
    if [ -n "$outside" ]; then
      block "Files changed while the spec $(active_spec) is not approved:" "$outside" \
        "No code may be written before approval. Undo these changes, then end with NEEDS_INPUT: asking the user to approve the spec."
    fi ;;
esac
if where=$(on_protected_branch); then
  block "Files changed on $where. Move the work to a branch: git switch -c feat/<name> (uncommitted changes come with you)."
fi

if [ -z "${CHECK_COMMANDS:-}" ]; then
  block "Quality checks are not configured (CHECK_COMMANDS in .claude/quality.conf is empty), so this work can't be verified." \
    "Run /setup-quality, or end with NEEDS_INPUT: asking the user how to verify it."
fi

# ---------- Slop and weakened tests ----------
CODE_EXT='\.(ts|tsx|js|jsx|mjs|cjs|py|go|rs|java|kt|kts|cs|rb|php|swift|scala|vue|svelte|c|h|cc|cpp|hpp|m|mm|dart|ex|exs|erl|clj|lua|r|pl|sh|bash|sql|tf)$'
TEST_PATH='(\.test\.|\.spec\.|(^|/)test_[^/]*\.py$|_test\.(py|go)$|(^|/)tests?/|(^|/)__tests__/|(^|/)spec/|Tests?\.(java|kt|cs|swift)$)'
ASSERT='expect\(|assert|\.should|\.to(Be|Equal|Have|Throw|Match|Contain)|t\.(Error|Fatal|Fail)|require\.(Equal|True|False|NoError|Error|Nil)|assert_eq!|XCTAssert|Assert\.'
SLOP='(//|#|/\*|\*|--|<!--)[[:space:]]*(TODO|FIXME|XXX|HACK)\b|NotImplemented|[Nn]ot implemented|[Pp]laceholder (implementation|logic|code|for now)|(//|#) *[Pp]laceholder|rest of (the )?code|\.\.\. *(existing|rest)|console\.(log|debug)\(|debugger;?$|\b(it|test|describe)\.(only|skip)\(|\bx(it|describe|test)\(|@ts-ignore|@ts-nocheck|@ts-expect-error|eslint-disable|# *noqa|# *type: *ignore|pytest\.mark\.skip|t\.Skip\(|#\[ignore\]|@Disabled|@Ignore'

is_test() {
  if [ -n "${TEST_GLOBS:-}" ]; then
    local -a globs=(); read -ra globs <<< "$TEST_GLOBS"
    matches_any "$1" "${globs[@]}"
  else
    printf '%s' "$1" | grep -qE "$TEST_PATH"
  fi
}

SLOP_FOUND=""
WEAK_TESTS=""
while IFS= read -r f; do
  [ -n "$f" ] || continue
  if [ ! -e "$f" ]; then
    is_test "$f" && git cat-file -e "$BASE:$f" 2>/dev/null && WEAK_TESTS+="  $f: test file deleted or moved out of the tests"$'\n'
    continue
  fi
  printf '%s' "$f" | grep -qE "$CODE_EXT" || continue
  if printf '%s\n' "$NEW_UNTRACKED" | grep -qxF "$f"; then
    added=$(cat "$f"); removed=""
  else
    d=$(git diff -U0 --no-renames "$BASE" -- "$f")
    added=$(printf '%s\n' "$d" | grep -E '^\+' | grep -vE '^\+\+\+' | sed 's/^+//')
    removed=$(printf '%s\n' "$d" | grep -E '^-' | grep -vE '^---' | sed 's/^-//')
  fi
  hits=$(printf '%s\n' "$added" | grep -E "$SLOP" | grep -v 'slop-ok' || true)
  [ -n "$hits" ] && SLOP_FOUND+="  $f"$'\n'"$(printf '%s\n' "$hits" | sed 's/^/      /')"$'\n'
  if is_test "$f"; then
    n_add=$(printf '%s\n' "$added" | grep -cE "$ASSERT" || true)
    n_rem=$(printf '%s\n' "$removed" | grep -cE "$ASSERT" || true)
    [ "${n_rem:-0}" -gt "${n_add:-0}" ] && WEAK_TESTS+="  $f: $n_rem assertion lines removed, $n_add added"$'\n'
  fi
done <<< "$ALL_CHANGED"

# ---------- Project checks (the same script CI runs); skipped if nothing changed since the last pass ----------
LOG=$(mktemp)
trap 'rm -f "$LOG"' EXIT
CHECKS_FAILED=false
HASH=$( { echo "$BASE"; git diff "$BASE" 2>/dev/null; printf '%s\n' "$NEW_UNTRACKED" | while IFS= read -r f; do [ -f "$f" ] && { echo "$f"; cat "$f"; }; done; cat .claude/quality.conf; } | git hash-object --stdin)
if [ "$(cat "$STATE/checks-passed" 2>/dev/null)" != "$HASH" ]; then
  if scripts/run-checks.sh >"$LOG" 2>&1; then echo "$HASH" > "$STATE/checks-passed"; else CHECKS_FAILED=true; fi
fi

# ---------- Verdict ----------
[ -z "$SLOP_FOUND" ] && [ -z "$WEAK_TESTS" ] && ! $CHECKS_FAILED && exit 0
{
  echo "You are not done yet."
  if [ -n "$SLOP_FOUND" ]; then
    echo; echo "Slop in lines added on this branch:"; printf '%s' "$SLOP_FOUND"
    echo "Finish or remove these. If one is truly intentional, end that line with a comment: slop-ok: <reason>"
  fi
  if [ -n "$WEAK_TESTS" ]; then
    echo; echo "Tests were weakened:"; printf '%s' "$WEAK_TESTS"
    echo "Restore them and fix the code instead. If removing them is truly right (the behavior was removed on purpose), explain why in a line starting NEEDS_INPUT:"
  fi
  if $CHECKS_FAILED; then
    echo; echo "Checks failed (scripts/run-checks.sh). Output (last 80 lines):"; tail -n 80 "$LOG"
    echo; echo "Fix the root cause. Do not skip, delete or weaken tests."
  fi
  echo; echo "If you are stuck or need a decision from the user, end your message with a line starting NEEDS_INPUT:, say what is failing, and explain."
} >&2
exit 2
