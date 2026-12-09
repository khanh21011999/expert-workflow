#!/usr/bin/env bash
# Installs the expert-workflow kit into a project and pre-configures it for the project's stack.
# Usually run for you by the /expert-workflow:init command; you can also run it from a terminal.
#
#   ./install.sh [PROJECT_DIR] [--upgrade] [--no-selftest] [--statusline]
#
# Safe on existing projects: your CLAUDE.md, settings.json, quality.conf, rules and workflows are kept
# and merged, never overwritten. --upgrade replaces only the kit-owned files (hooks, scripts, agents,
# skills, workflows) with this version. --statusline shows the workflow state and the next command in
# Claude Code's status line (written to your personal .claude/settings.local.json). Detected settings are guesses from files in the project;
# /setup-quality (or /expert-workflow:init) then verifies each one by running it.
set -uo pipefail   # no -e: detection treats "not found" as normal; real failures are handled explicitly

REPO=$(cd "$(dirname "$0")" && pwd -P)
KIT="$REPO/kit"
[ -d "$KIT/.claude/hooks" ] || { echo "error: kit/ not found next to install.sh" >&2; exit 1; }
TARGET="" UPGRADE=false SELFTEST=true STATUSLINE=false
for arg in "$@"; do
  case "$arg" in
    --upgrade) UPGRADE=true ;;
    --no-selftest) SELFTEST=false ;;
    --statusline) STATUSLINE=true ;;
    -h|--help) sed -n '2,14p' "$0"; exit 0 ;;
    -*) echo "Unknown option: $arg" >&2; exit 1 ;;
    *) TARGET="$arg" ;;
  esac
done

say()  { printf '%s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }

for tool in git jq perl; do command -v "$tool" >/dev/null || die "$tool is required (the guardrails fail closed without it). Install it and run again."; done

# ---------------------------------------------------------------- project install
TARGET=$(cd "${TARGET:-.}" 2>/dev/null && pwd -P) || die "project folder not found: ${TARGET:-.}"
case "$TARGET" in "$REPO"|"$REPO"/*) die "run this against your project, not the kit repository: ./install.sh /path/to/project" ;; esac
cd "$TARGET" || die "cannot enter $TARGET"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || die "$TARGET is not a git repository (run git init first)"

# Validate before changing anything, so a problem never leaves a half-finished install.
if [ -f .claude/settings.json ] && ! jq empty .claude/settings.json >/dev/null 2>&1; then
  die ".claude/settings.json is not valid JSON; fix it and run again (nothing was changed)"
fi
if [ -f .claude/quality.conf ] && ! bash -n .claude/quality.conf 2>/dev/null; then
  die ".claude/quality.conf has a syntax error; fix it and run again (nothing was changed)"
fi

INSTALLED=() KEPT=() MERGED=() UPDATED=()

# Kit-owned files: replaced on --upgrade. Project-owned files: never overwritten.
copy_kit_file() { # src-relative-path
  local rel="$1" src="$KIT/$1"
  if [ -e "$rel" ]; then
    if $UPGRADE && ! cmp -s "$src" "$rel"; then cp "$src" "$rel"; UPDATED+=("$rel"); fi
  else
    mkdir -p "$(dirname "$rel")" && cp "$src" "$rel" || die "could not write $rel"; INSTALLED+=("$rel")
  fi
}
copy_project_file() { # src-relative-path [dest]
  local rel="$1" dest="${2:-$1}"
  if [ -e "$dest" ]; then KEPT+=("$dest")
  else mkdir -p "$(dirname "$dest")" && cp "$KIT/$rel" "$dest" || die "could not write $dest"; INSTALLED+=("$dest"); fi
}

while IFS= read -r f; do copy_kit_file "$f"; done < <(cd "$KIT" && find .claude/hooks .claude/agents .claude/skills .claude/workflows scripts -type f | sed 's#^\./##' | sort)
for f in $(cd "$KIT" && ls .claude/rules/*.md); do copy_project_file "$f"; done
copy_project_file specs/TEMPLATE.md
copy_project_file docs/adr/TEMPLATE.md
copy_project_file .claude/.gitignore
for line in .state/ loop-logs/ settings.local.json worktrees/ agent-memory-local/; do   # older installs lack newer entries
  grep -qxF "$line" .claude/.gitignore || { echo "$line" >> .claude/.gitignore; MERGED+=(".claude/.gitignore ($line)"); }
done
for f in quality.yml claude.yml claude-review.yml; do copy_project_file ".github/workflows/$f"; done
chmod +x .claude/hooks/*.sh scripts/*.sh

# ---- settings.json: merge permissions and hooks into any existing file
if [ -f .claude/settings.json ]; then
  tmp=$(mktemp)
  jq -s '
    def uniq_list: reduce .[] as $x ([]; if index([$x]) then . else . + [$x] end);
    .[0] as $mine | .[1] as $kit
    | $mine
    | .permissions.deny  = ((($mine.permissions.deny // []) + ($kit.permissions.deny // [])) | uniq_list)
    | .permissions.ask   = ((($mine.permissions.ask  // []) + ($kit.permissions.ask  // [])) | uniq_list)
    | .hooks = (reduce ($kit.hooks | to_entries[]) as $e (($mine.hooks // {});
        .[$e.key] = (((.[$e.key] // []) + $e.value) | uniq_list)))
  ' .claude/settings.json "$KIT/.claude/settings.json" > "$tmp" || die ".claude/settings.json is not valid JSON; fix it and run again"
  if cmp -s "$tmp" .claude/settings.json; then rm -f "$tmp"; else mv "$tmp" .claude/settings.json; MERGED+=(".claude/settings.json"); fi
else
  mkdir -p .claude; cp "$KIT/.claude/settings.json" .claude/settings.json; INSTALLED+=(".claude/settings.json")
fi

# ---- status line (opt-in, personal): never replaces one you already have
if $STATUSLINE; then
  local_settings=.claude/settings.local.json
  [ -f "$local_settings" ] || echo '{}' > "$local_settings"
  if jq -e '.statusLine' "$local_settings" >/dev/null 2>&1; then
    KEPT+=("$local_settings (you already have a status line)")
  else
    tmp=$(mktemp)
    jq '.statusLine = {type: "command", command: "\"${CLAUDE_PROJECT_DIR:-.}\"/.claude/hooks/statusline.sh"}' "$local_settings" > "$tmp" \
      || die "$local_settings is not valid JSON; fix it and run again"
    mv "$tmp" "$local_settings"; MERGED+=("$local_settings (status line)")
  fi
fi

# ---- CLAUDE.md: keep yours; add the kit's working rules if they are missing
if [ -f CLAUDE.md ]; then
  if ! grep -q '^# How to work here' CLAUDE.md; then
    { echo; sed -n '/^# How to work here/,/^# Gotchas/p' "$KIT/CLAUDE.md" | sed '$d'; } >> CLAUDE.md
    MERGED+=("CLAUDE.md (added: How to work here, Definition of done)")
  else
    KEPT+=("CLAUDE.md")
  fi
else
  cp "$KIT/CLAUDE.md" CLAUDE.md; INSTALLED+=("CLAUDE.md")
fi

# ---- .gitignore: progress notes are working notes
if ! grep -qxF 'specs/*.progress.md' .gitignore 2>/dev/null; then
  printf '\n# Claude workflow kit: working notes\nspecs/*.progress.md\n' >> .gitignore; MERGED+=(".gitignore")
fi

# ---------------------------------------------------------------- detect the stack
DETECTED=()
STACK="" SOURCE_PATHS="" TEST_GLOBS="" CHECK="" FULL="" FORMAT="" ARCH="" DUP="" SECRETS="" AUDIT="" COVER="" MUTATE=""
PUBLIC_API="" PROTECTED_PATHS_D=""
add_check() { CHECK="${CHECK:+$CHECK
}$1"; }
has() { command -v "$1" >/dev/null 2>&1; }
first_dir() { for d in "$@"; do [ -d "$d" ] && { echo "$d"; return 0; }; done; return 0; }

src=$(first_dir src app lib packages internal cmd)
SOURCE_PATHS="${src:-.}"

if [ -f package.json ]; then
  pm=npm x="npx --no-install"
  [ -f pnpm-lock.yaml ] && pm=pnpm x="pnpm exec"
  [ -f yarn.lock ] && pm=yarn x="yarn"
  { [ -f bun.lockb ] || [ -f bun.lock ]; } && pm=bun x="bunx"
  script() { jq -e --arg s "$1" '.scripts[$s] // empty' package.json >/dev/null 2>&1; }
  dep()    { jq -e --arg d "$1" '(.dependencies // {}) + (.devDependencies // {}) | has($d)' package.json >/dev/null 2>&1; }
  lang="JavaScript"; { [ -f tsconfig.json ] || dep typescript; } && lang="TypeScript"
  fw=""; for f in next react vue svelte @angular/core express fastify @nestjs/core; do dep "$f" && fw="$fw, $f"; done
  STACK="$lang, Node, $pm$fw"
  if script typecheck; then add_check "$pm run typecheck"; elif [ "$lang" = TypeScript ]; then add_check "$x tsc --noEmit"; fi
  if script lint; then add_check "$pm run lint"; elif dep eslint; then add_check "$x eslint . --max-warnings 0"; fi
  if script test && ! jq -r '.scripts.test' package.json | grep -q 'no test specified'; then add_check "$pm test"; fi
  if dep vitest; then FULL="${CHECK/$pm test/$x vitest run --coverage}"
  elif dep jest; then FULL="${CHECK/$pm test/$x jest --coverage}"; fi
  { dep prettier || ls .prettierrc* prettier.config.* >/dev/null 2>&1; } && FORMAT="$x prettier --write --ignore-unknown {file}"
  for c in .dependency-cruiser.cjs .dependency-cruiser.js .dependency-cruiser.mjs .dependency-cruiser.json; do
    [ -f "$c" ] && dep dependency-cruiser && ARCH="$x depcruise --config $c $SOURCE_PATHS" && break
  done
  dep jscpd && DUP="$x jscpd --threshold 3 --gitignore $SOURCE_PATHS"
  case "$pm" in
    npm) AUDIT="npm audit --audit-level=high" ;;
    pnpm) AUDIT="pnpm audit --audit-level high" ;;
    yarn) if [ -f .yarnrc.yml ]; then AUDIT="yarn npm audit --severity high"; else AUDIT="yarn audit --level high"; fi ;;
  esac
  dep @stryker-mutator/core && MUTATE="$x stryker run"
  TEST_GLOBS="*.test.* *.spec.* tests/* test/* __tests__/*"
  DETECTED+=("Node project ($pm)")
fi

if [ -f pyproject.toml ] || [ -f requirements.txt ] || [ -f setup.py ]; then
  run=""; [ -f uv.lock ] && run="uv run "; [ -f poetry.lock ] && run="poetry run "
  pyhas() { grep -qsiE "$1" pyproject.toml requirements*.txt setup.cfg setup.py 2>/dev/null; }
  STACK="${STACK:+$STACK; }Python${run:+ (${run% })}"
  { pyhas '^\[tool\.ruff' || pyhas '\bruff\b' || [ -f ruff.toml ]; } && { add_check "${run}ruff check ."; add_check "${run}ruff format --check ."; FORMAT="${FORMAT:-${run}ruff format {file}}"; }
  if [ -z "$FORMAT" ] && pyhas '\bblack\b'; then FORMAT="${run}black -q {file}"; fi
  { pyhas '^\[tool\.mypy' || pyhas '\bmypy\b' || [ -f mypy.ini ]; } && add_check "${run}mypy ${src:-.}"
  if pyhas '\bpytest\b' || [ -d tests ]; then
    add_check "${run}pytest -q -x"
    pyhas 'pytest-cov' && FULL="${CHECK/${run}pytest -q -x/${run}pytest -q --cov --cov-report=xml}"
  fi
  { [ -f .importlinter ] || pyhas '^\[importlinter'; } && ARCH="${run}lint-imports"
  pyhas 'pip-audit' && AUDIT="${AUDIT:-${run}pip-audit}"
  pyhas 'mutmut' && MUTATE="${MUTATE:-${run}mutmut run}"
  pyhas 'diff-cover' && [ -n "$FULL" ] && COVER="${run}diff-cover coverage.xml --compare-branch=origin/\$BASE_BRANCH --fail-under=80"
  TEST_GLOBS="${TEST_GLOBS:+$TEST_GLOBS }tests/* test_*.py *_test.py"
  DETECTED+=("Python project${run:+ (${run% })}")
fi

if [ -f go.mod ]; then
  STACK="${STACK:+$STACK; }Go $(awk '/^go /{print $2}' go.mod)"
  add_check "go vet ./..."
  ls .golangci.* >/dev/null 2>&1 && add_check "golangci-lint run"
  add_check "go test ./..."
  FULL="${CHECK/go test .\/.../go test -coverprofile=coverage.out ./...}"
  FORMAT="${FORMAT:-gofmt -w {file}}"
  has govulncheck && AUDIT="${AUDIT:-govulncheck ./...}"
  TEST_GLOBS="${TEST_GLOBS:+$TEST_GLOBS }*_test.go"
  DETECTED+=("Go module")
fi

if [ -f Cargo.toml ]; then
  ed=$(awk -F'"' '/^edition/{print $2; exit}' Cargo.toml)
  STACK="${STACK:+$STACK; }Rust${ed:+ (edition $ed)}"
  add_check "cargo clippy --all-targets -- -D warnings"
  add_check "cargo test"
  FORMAT="${FORMAT:-rustfmt --edition ${ed:-2021} {file}}"
  has cargo-audit && AUDIT="${AUDIT:-cargo audit}"
  has cargo-mutants && MUTATE="${MUTATE:-cargo mutants}"
  TEST_GLOBS="${TEST_GLOBS:+$TEST_GLOBS }tests/*"
  DETECTED+=("Rust crate")
fi

if [ -x gradlew ]; then
  STACK="${STACK:+$STACK; }JVM (Gradle)"; add_check "./gradlew check"; TEST_GLOBS="${TEST_GLOBS:+$TEST_GLOBS }src/test/*"; DETECTED+=("Gradle build")
elif [ -f pom.xml ]; then
  mvn="mvn"; [ -x mvnw ] && mvn="./mvnw"
  STACK="${STACK:+$STACK; }JVM (Maven)"; add_check "$mvn -q verify"; TEST_GLOBS="${TEST_GLOBS:+$TEST_GLOBS }src/test/*"; DETECTED+=("Maven build")
fi

has gitleaks && SECRETS='for f in {files}; do gitleaks dir --no-banner --redact "$f" || exit 1; done'

api=""; for g in openapi.yaml openapi.yml openapi.json swagger.yaml swagger.json; do [ -f "$g" ] && api="$api $g"; done
ls ./*.proto proto/*.proto >/dev/null 2>&1 && api="$api *.proto"
for d in src/api api src/routes app/api; do [ -d "$d" ] && api="$api $d/*"; done
PUBLIC_API="${api# }"

gen=""; for d in src/generated generated src/__generated__ gen; do [ -d "$d" ] && gen="$gen $d/*"; done
PROTECTED_PATHS_D="${gen# }"

base=$(git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#^origin/##')
[ -z "$base" ] && for b in main master develop; do git rev-parse -q --verify "$b" >/dev/null && { base=$b; break; }; done
BASE="${base:-main}"
PROTECTED="$BASE"; for b in main master develop; do [ "$b" != "$BASE" ] && PROTECTED="$PROTECTED $b"; done

# ---------------------------------------------------------------- write quality.conf (only empty fields)
conf=.claude/quality.conf
if [ ! -f "$conf" ]; then cp "$KIT/.claude/quality.conf" "$conf"; INSTALLED+=("$conf"); fi
FILLED=()
set_field() { # name value: fills NAME="" only; escapes for a double-quoted bash string
  local name="$1" value="$2"
  [ -z "$value" ] && return 0
  grep -qE "^$name=\"\"" "$conf" || return 0
  NAME="$name" VALUE="$value" perl -0pi -e '
    my $v = $ENV{VALUE}; $v =~ s/([\\"\$`])/\\$1/g;
    s/^\Q$ENV{NAME}\E=""/$ENV{NAME}="$v"/m' "$conf"
  FILLED+=("$name")
}
set_field STACK "$STACK"
set_field SOURCE_PATHS "$SOURCE_PATHS"
set_field TEST_GLOBS "$TEST_GLOBS"
set_field CHECK_COMMANDS "$CHECK"
set_field FULL_CHECK_COMMANDS "$FULL"
set_field FORMAT_COMMAND "$FORMAT"
set_field ARCHITECTURE_COMMAND "$ARCH"
set_field DUPLICATION_COMMAND "$DUP"
set_field SECRETS_COMMAND "$SECRETS"
set_field AUDIT_COMMAND "$AUDIT"
set_field COVERAGE_COMMAND "$COVER"
set_field MUTATION_COMMAND "$MUTATE"
set_field PUBLIC_API_GLOBS "$PUBLIC_API"
set_field PROTECTED_PATHS "$PROTECTED_PATHS_D"
grep -q '^BASE_BRANCH=main$' "$conf" && [ "$BASE" != main ] && perl -pi -e "s/^BASE_BRANCH=main\$/BASE_BRANCH=$BASE/" "$conf" && FILLED+=("BASE_BRANCH")
grep -q '^PROTECTED_BRANCHES="main master develop"$' "$conf" && perl -pi -e "s/^PROTECTED_BRANCHES=\"main master develop\"\$/PROTECTED_BRANCHES=\"$PROTECTED\"/" "$conf"
grep -q '^SETUP_VERIFIED=""' "$conf" && perl -pi -e 's/^SETUP_VERIFIED=""/SETUP_VERIFIED="no"/' "$conf"

# ---------------------------------------------------------------- report
say ""
say "Installed the workflow kit into $TARGET"
[ ${#DETECTED[@]} -gt 0 ] && say "Detected: ${DETECTED[*]}" || say "Detected: no known stack. /expert-workflow:init or /setup-quality will ask you."
[ ${#INSTALLED[@]} -gt 0 ] && say "Added ${#INSTALLED[@]} files."
[ ${#UPDATED[@]} -gt 0 ] && say "Updated kit files: ${UPDATED[*]}"
[ ${#MERGED[@]} -gt 0 ] && say "Merged into your files: ${MERGED[*]}"
[ ${#KEPT[@]} -gt 0 ] && say "Kept your versions of: ${KEPT[*]}"
if [ ${#FILLED[@]} -gt 0 ]; then
  say "Pre-filled in .claude/quality.conf (guesses until verified): ${FILLED[*]}"
fi
missing=$(grep -E '^[A-Z_]+=""' "$conf" | cut -d= -f1 | tr '\n' ' ')
[ -n "$missing" ] && say "Still empty (no evidence found): $missing"

if $SELFTEST; then
  say ""
  say "Running the guardrail self-test..."
  if scripts/selftest.sh >/tmp/claude-kit-selftest.log 2>&1; then
    say "$(tail -n 1 /tmp/claude-kit-selftest.log)"
  else
    tail -n 20 /tmp/claude-kit-selftest.log
    die "the self-test failed; the guardrails may not work on this machine (log: /tmp/claude-kit-selftest.log)"
  fi
fi

say ""
say "Next:"
say "  1. Start (or restart) Claude Code in this project so the new hooks load."
say "  2. Run /setup-quality: Claude runs every pre-filled command to verify it, fills the rest,"
say "     drafts CLAUDE.md and adapts .claude/rules/ to this project, then asks for your approval."
say "  3. Review the changes and commit them on a branch."
