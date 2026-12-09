#!/usr/bin/env bash
# Inner loop: implement an APPROVED spec unattended, then verify and review, repeating until
# the checks pass and the reviewer finds no blocker or major issue.
#
#   scripts/claude-loop.sh specs/<name>.md
#
# Each round:  implement/fix  →  checks (the Stop hook's checks)  →  fresh reviewer on the full diff
# Exits:  0 done · 1 usage/setup error · 3 needs a human (asked for input, stalled, or out of rounds)
# The loop makes checkpoint commits on a feature branch; it never pushes or merges. You review and run /ship.
#
# Settings (environment variables):
#   MAX_ROUNDS=4         rounds before handing back to you
#   ROUND_BUDGET=5       USD cap for each Claude call (implement or review)
#   IMPL_TURNS=80        max turns for each implement call
#   REVIEW_TURNS=40      max turns for each review call
#   PERMISSION_MODE=auto permission mode for the implementer (auto, acceptEdits, ...)
#   IMPL_MODEL=          model for the implementer (empty = your default)
#   REVIEW_MODEL=        model for the reviewer; a different model than the writer catches different mistakes
set -uo pipefail

SPEC="${1:-}"
MAX_ROUNDS="${MAX_ROUNDS:-4}"
ROUND_BUDGET="${ROUND_BUDGET:-5}"
IMPL_TURNS="${IMPL_TURNS:-80}"
REVIEW_TURNS="${REVIEW_TURNS:-40}"
PERMISSION_MODE="${PERMISSION_MODE:-auto}"
IMPL_MODEL="${IMPL_MODEL:-}"
REVIEW_MODEL="${REVIEW_MODEL:-}"

ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "Run this inside a git repository." >&2; exit 1; }
cd "$ROOT" || exit 1
export CLAUDE_PROJECT_DIR="$ROOT"
[ -n "$SPEC" ] && [ -f "$SPEC" ] || { echo "Usage: scripts/claude-loop.sh specs/<name>.md" >&2; exit 1; }
command -v claude >/dev/null || { echo "Claude Code (claude) is not installed." >&2; exit 1; }
# shellcheck source=../.claude/hooks/lib.sh
. .claude/hooks/lib.sh
kit_init || { echo "Run this inside a git repository." >&2; exit 1; }
[ "$(spec_status "$SPEC")" = approved ] \
  || { echo "$SPEC is not approved (or changed since approval). Review it, then run scripts/approve-spec.sh $SPEC" >&2; exit 1; }

[ -n "${CHECK_COMMANDS:-}" ] || { echo "Quality checks are not configured: run /setup-quality first." >&2; exit 1; }

# Work happens on a branch, never on a protected one.
if on_protected_branch >/dev/null; then
  name=$(basename "$SPEC" .md)
  git switch -c "feat/$name" || { echo "Could not create branch feat/$name" >&2; exit 1; }
  echo "Created branch feat/$name"
fi

LOGS=".claude/loop-logs/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$STATE" "$LOGS"
echo "$SPEC" > "$STATE/active-spec"
echo "Budget: at most $((MAX_ROUNDS * 2)) Claude calls of up to \$$ROUND_BUDGET each."

# Baseline for the Stop hook's checks (same logic as the SessionStart hook: kept per branch).
ensure_baseline

# Reviews always see the whole pull request, including earlier rounds and sessions.
full_diff() { scripts/pr-diff.sh; }

# A comparable fingerprint of a round's problems: the failing lines without numbers, times or paths of temp files.
signature() { grep -E 'FAIL|Slop|weakened|Checks failed|\[(blocker|major)\]' | sed -E 's/[0-9]+//g; s#/tmp/[^ ]*##g' | sort -u; }

needs_human() {
  echo
  echo "Needs you: $1"
  echo "Logs: $LOGS"
  exit 3
}

FEEDBACK=""
PREVIOUS=""

for round in $(seq 1 "$MAX_ROUNDS"); do
  echo "== Round $round/$MAX_ROUNDS: implement"
  if [ "$round" -eq 1 ]; then
    TASK="Implement the approved spec $SPEC. Read it and CLAUDE.md first.
Start by writing one failing test per acceptance criterion and confirm they fail for the right reason.
Then do the tasks in order, running the relevant check after each, and make a checkpoint commit after each task.
Keep progress notes in ${SPEC%.md}.progress.md. Add the logs, docs and config the spec's non-functional section requires.
Do not change the spec.
If you are blocked or need a decision, end with a line starting NEEDS_INPUT: and explain."
  else
    TASK="Continue implementing the approved spec $SPEC. Fix the problems below at their root cause.
Do not weaken, skip or delete tests. Do not change the spec. Commit each fix as a checkpoint.
If you disagree with a finding, explain why in your final message instead of changing the code.
If you are blocked or need a decision, end with a line starting NEEDS_INPUT: and explain.

$FEEDBACK"
  fi

  impl_args=(-p --permission-mode "$PERMISSION_MODE" --max-turns "$IMPL_TURNS" --max-budget-usd "$ROUND_BUDGET")
  [ -n "$IMPL_MODEL" ] && impl_args+=(--model "$IMPL_MODEL")
  if ! claude "${impl_args[@]}" "$TASK" > "$LOGS/round$round-implement.md" 2>&1; then
    tail -n 20 "$LOGS/round$round-implement.md"
    needs_human "the implement run in round $round failed (see the log): authentication, budget or a crash."
  fi

  if grep -qE '^[[:space:]]*NEEDS_INPUT:' "$LOGS/round$round-implement.md"; then
    grep -A 20 -E '^[[:space:]]*NEEDS_INPUT:' "$LOGS/round$round-implement.md"
    needs_human "Claude asked for input in round $round."
  fi

  echo "== Round $round/$MAX_ROUNDS: checks"
  if ! { echo '{}' | CLAUDE_PROJECT_DIR="$ROOT" .claude/hooks/stop-check.sh 2> "$LOGS/round$round-checks.txt" \
         && scripts/quality-gate.sh >> "$LOGS/round$round-checks.txt" 2>&1; }; then
    FEEDBACK="The automated checks failed:
$(cat "$LOGS/round$round-checks.txt")"
  else
    echo "== Round $round/$MAX_ROUNDS: review"
    review_args=(-p --agent reviewer --max-turns "$REVIEW_TURNS" --max-budget-usd "$ROUND_BUDGET"
      --append-system-prompt-file .claude/skills/engineering-standards/SKILL.md)
    [ -n "$REVIEW_MODEL" ] && review_args+=(--model "$REVIEW_MODEL")
    { echo "TASK: implement the spec below."; echo; cat "$SPEC"; echo; echo "FULL DIFF OF THE CHANGE:"; full_diff; } \
      | claude "${review_args[@]}" "Review this change. The spec and the complete diff are on stdin. Check every acceptance criterion has a passing test." \
      > "$LOGS/round$round-review.md" 2>&1

    # A review counts only if it completed: it must list the sections it checked.
    if ! grep -q 'Standard sections checked' "$LOGS/round$round-review.md"; then
      tail -n 20 "$LOGS/round$round-review.md"
      needs_human "the review in round $round did not complete (see the log), so the change is not verified."
    fi
    BLOCKING=$(grep -E '\[(blocker|major)\]' "$LOGS/round$round-review.md" || true)
    if [ -z "$BLOCKING" ]; then
      echo
      echo "Done in $round round(s): checks pass and the reviewer found no blocker or major issue."
      MINOR=$(grep -E '\[minor\]' "$LOGS/round$round-review.md" || true)
      [ -n "$MINOR" ] && { echo "Minor findings left for you to judge:"; echo "$MINOR"; }
      echo "Next: read the diff, then run /ship. Logs: $LOGS"
      exit 0
    fi
    FEEDBACK="A fresh reviewer found these problems:
$BLOCKING"
  fi

  SIG=$(printf '%s\n' "$FEEDBACK" | signature)
  if [ -n "$SIG" ] && [ "$SIG" = "$PREVIOUS" ]; then
    needs_human "Round $round produced the same problems as the round before; the loop is stuck."
  fi
  PREVIOUS="$SIG"
  echo "$FEEDBACK" | head -n 15
done

needs_human "Reached $MAX_ROUNDS rounds without passing. Remaining problems:
$FEEDBACK"
