#!/usr/bin/env bash
# Tests for the kit's two scripts (the session tracker and the status line) and the installer.
# Runs in throwaway repositories; needs git and jq. Exit 0 = all pass.
set -uo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd -P)
PASS=0 FAIL=0
check() { if [ "$2" = "$3" ]; then PASS=$((PASS + 1)); else FAIL=$((FAIL + 1)); printf 'FAIL: %s\n  expected: %s\n  got:      %s\n' "$1" "$2" "$3"; fi; }
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
repo() { # fresh repository with the kit installed, committed on main
  local d; d=$(mktemp -d "$TMP/r.XXXX"); cd "$d" || exit 1
  git init -q -b main && git config user.email t@example.com && git config user.name Test && git config commit.gpgsign false
  mkdir -p src && echo 'one' > src/a.txt && echo 'mine' > notes.txt
  git add src && git commit -qm init
  "$REPO/install.sh" "$d" >/dev/null || { echo "install failed"; exit 1; }
  git add -A -- . ':!notes.txt' && git commit -qm kit
  export CLAUDE_PROJECT_DIR="$d"
}
T=.claude/hooks/track-changes.sh
start() { printf '{"session_id":"%s","cwd":"%s","source":"%s"}' "$1" "$PWD" "${2:-startup}" | $T start >/dev/null; }

echo "session tracker"
repo
echo 'user edit before the session' >> src/a.txt
start s1
check "nothing changed right after start" "" "$($T files)"
git switch -qc feat/x
echo two > src/b.txt; git add src/b.txt; git commit -qm b
echo 'claude edit' >> src/a.txt; echo three > src/c.txt
check "committed, edited and new files on a branch made mid-session" "src/a.txt src/b.txt src/c.txt" "$($T files | tr '\n' ' ' | sed 's/ $//')"
check "the user's earlier edit is not in the session diff" "0" "$($T diff | grep -c '^[+-]user edit before')"
check "Claude's edit is in the session diff" "1" "$($T diff | grep -c '^+claude edit')"
check "a file untracked before the session is not counted" "0" "$($T files | grep -c notes.txt)"
start s1 resume
check "resuming keeps the session's starting point" "3" "$($T files | wc -l | tr -d ' ')"
check "branch diff covers the pull request, not files untracked before the session" "3" "$($T branch | grep -c '^diff --git a/src/')"
check "size counts changed lines" "4" "$($T size)"
printf '{"lockfileVersion": 3}\n' > package-lock.json; echo 'a=1' > src/app.min.js
check "lock and minified files stay out of the review diff" "0" "$($T branch | grep -c '^diff --git a/\(package-lock.json\|src/app.min.js\)')"
check "a note names the lock and minified files left out" "1" "$($T branch | grep -c 'Not shown.*package-lock.json.*src/app.min.js')"
check "lock and minified files don't count toward the size" "4" "$($T size)"
rm -f package-lock.json src/app.min.js
mkdir -p .claude/.state && echo x > .claude/.state/junk
check "session state is never reported" "0" "$($T files | grep -c '\.claude/\.state')"
echo '{"session_id":"s1;rm -rf /","cwd":"'"$PWD"'"}' | $T start >/dev/null
check "odd characters in a session id are dropped" "1" "$(ls .claude/.state/sessions/s1rm-rf.base 2>/dev/null | wc -l | tr -d ' ')"
for i in $(seq 1 33); do start "n$i"; done
check "only the 30 most recent sessions are kept" "30" "$(ls .claude/.state/sessions/*.base | wc -l | tr -d ' ')"
check "unknown mode is an error" "2" "$($T nope >/dev/null 2>&1; echo $?)"

echo "status line"
repo; start s2
line=$(printf '{"workspace":{"current_dir":"%s"}}' "$PWD" | .claude/hooks/statusline.sh)
check "fresh project points at setup" "⎇ main · next: /setup-quality" "$line"
sed -i.bak 's/<FILL: command[^>]*>/true/g' AGENTS.md && rm -f AGENTS.md.bak
git switch -qc feat/y; echo x >> src/a.txt
mkdir -p specs .claude/.state; printf 'Status: approved (2026-12-09)\n# Y\n' > specs/y.md; echo specs/y.md > .claude/.state/active-spec
line=$(printf '{"workspace":{"current_dir":"%s"}}' "$PWD" | .claude/hooks/statusline.sh)
start s3
other=$(printf '{"session_id":"s2","workspace":{"current_dir":"%s"}}' "$PWD" | .claude/hooks/statusline.sh)
check "status line counts its own session, not the latest one" "3" "$(printf '%s' "$other" | sed -E 's/.* ([0-9]+) changed this session.*/\1/')"
check "status line shows changes, spec and next step" "⎇ feat/y · 3 changed this session · spec y: approved · next: /do build it  ·  /do ship it" "$line"

echo "installer"
repo
check "Claude GitHub workflows only when asked" "quality.yml" "$(ls .github/workflows | tr '\n' ' ' | sed 's/ $//')"
d=$(mktemp -d "$TMP/ci.XXXX"); ( cd "$d" && git init -q && "$REPO/install.sh" "$d" --claude-ci >/dev/null )
check "--claude-ci adds the Claude GitHub workflows" "claude-review.yml claude.yml quality.yml" "$(ls "$d/.github/workflows" | tr '\n' ' ' | sed 's/ $//')"
check "second install changes nothing" "" "$("$REPO/install.sh" "$PWD" >/dev/null; git status --porcelain -- . ':!notes.txt')"
check "hooks: tracker and the finish check" "SessionStart:command Stop:agent" "$(jq -r '.hooks | to_entries[] | "\(.key):\(.value[0].hooks[0].type)"' .claude/settings.json | tr '\n' ' ' | sed 's/ $//')"
check "a fresh install writes AGENTS.md and no CLAUDE.md" "AGENTS.md:yes CLAUDE.md:no" "AGENTS.md:$([ -f AGENTS.md ] && echo yes || echo no) CLAUDE.md:$([ -f CLAUDE.md ] && echo yes || echo no)"
d=$(mktemp -d "$TMP/c.XXXX"); ( cd "$d" && git init -q && printf '# Our notes\nUse tabs.\n' > CLAUDE.md && "$REPO/install.sh" "$d" >/dev/null && "$REPO/install.sh" "$d" >/dev/null )
check "a team's own CLAUDE.md is kept and imports AGENTS.md once" "Use tabs. 1" "$(grep -c 'Use tabs.' "$d/CLAUDE.md" | sed 's/1/Use tabs./') $(grep -cx '@AGENTS.md' "$d/CLAUDE.md")"
d=$(mktemp -d "$TMP/m.XXXX"); ( cd "$d" && git init -q && git config user.email t@example.com && git config user.name Test && git config commit.gpgsign false \
  && sed 's/AGENTS\.md/CLAUDE.md/g' "$REPO/kit/AGENTS.md" > CLAUDE.md && git add CLAUDE.md && git commit -qm old && "$REPO/install.sh" "$d" --upgrade >/dev/null )
check "a CLAUDE.md from an earlier kit becomes AGENTS.md" "AGENTS.md:yes CLAUDE.md:no mentions:0" "AGENTS.md:$([ -f "$d/AGENTS.md" ] && echo yes || echo no) CLAUDE.md:$([ -f "$d/CLAUDE.md" ] && echo yes || echo no) mentions:$(grep -c 'CLAUDE\.md' "$d/AGENTS.md")"
mkdir -p .claude/skills/plan .claude/skills/ship .claude/skills/review .claude/workflows
printf -- '---\nname: plan\ndescription: Research the codebase and write a spec (specs/<name>.md) that meets it\n---\n' > .claude/skills/plan/SKILL.md
printf -- '---\nname: ship\ndescription: Final checks, clean commits and a small, well-described pull request.\n---\n' > .claude/skills/ship/SKILL.md
printf -- '---\nname: review\ndescription: Our team review checklist\n---\n' > .claude/skills/review/SKILL.md
printf "export const meta = {\n  name: 'deep-review',\n}\n" > .claude/workflows/deep-review.js
"$REPO/install.sh" "$PWD" --upgrade >/dev/null
check "upgrade removes the old kit /plan, /ship and /deep-review" "0" "$(ls .claude/skills/plan .claude/skills/ship .claude/workflows 2>/dev/null | wc -l | tr -d ' ')"
check "upgrade keeps a team's own skill that shares an old name" "1" "$(ls .claude/skills/review/SKILL.md 2>/dev/null | wc -l | tr -d ' ')"
mkdir -p "$TMP/s" && cd "$TMP/s" && git init -q && mkdir -p .claude/skills/test && printf -- '---\nname: test\ndescription: Our own test skill\n---\n' > .claude/skills/test/SKILL.md
out=$("$REPO/install.sh" "$PWD" 2>&1); "$REPO/install.sh" --upgrade "$PWD" >/dev/null 2>&1
check "install and upgrade keep a team's own skill with a kit name" "Our own" "$(grep -o 'Our own' .claude/skills/test/SKILL.md)"
check "install reports the kept file" "1" "$(grep -c 'Kept your own files.*skills/test/SKILL.md' <<< "$out")"
check "a kept file is not in the kit manifest" "0" "$(grep -c 'skills/test/SKILL.md' .claude/kit-manifest.txt)"
check "the kit's other new skills are installed" "1" "$(ls .claude/skills/audit/SKILL.md | wc -l | tr -d ' ')"
mkdir -p "$TMP/u" && cd "$TMP/u" && git init -q && mkdir .claude && echo '{bad' > .claude/settings.json
check "invalid settings stop the install before any change" "1 1" "$("$REPO/install.sh" "$PWD" >/dev/null 2>&1; echo "$? $(find . -path ./.git -prune -o -type f -print | wc -l | tr -d ' ')")"

echo
echo "Tests: $PASS passed, $FAIL failed."
[ "$FAIL" -eq 0 ]
