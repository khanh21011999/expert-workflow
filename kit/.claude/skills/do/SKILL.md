---
name: do
description: The one command to remember. Say what you want in plain words; this picks the right workflow (spec, feature, bugfix, refactor, spike, spec-review, ship, release, learn), says which and why, and follows it. With no words, it shows where you are and what to type next.
argument-hint: "<what you want, in plain words>  (or nothing: where am I?)"
disable-model-invocation: true
---
Request: $ARGUMENTS

You pick the workflow for this request and follow it exactly. The user remembers only this command, so choose well and say what you chose.

## Where things stand (collected when this command ran)

```!
echo "Branch: $(git branch --show-current 2>/dev/null || echo detached)"
echo "Base branch: $(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null || echo 'unknown (see AGENTS.md)')"
s=$(cat .claude/.state/active-spec 2>/dev/null); if [ -n "$s" ] && [ -f "$s" ]; then echo "Active spec: $s ($(grep -m1 -i '^Status:' "$s"))"; else echo "Active spec: none"; fi
grep -q '<FILL: command' AGENTS.md 2>/dev/null && echo "Setup: the Commands in AGENTS.md are not filled in yet"
grep -c '<FILL' AGENTS.md 2>/dev/null | sed 's/^/Unfilled AGENTS.md lines: /'
echo "Changed this session: $(CLAUDE_TRACK_SESSION="${CLAUDE_SESSION_ID}" .claude/hooks/track-changes.sh files 2>/dev/null | wc -l | tr -d ' ') files"
echo "Uncommitted files: $(git status --short 2>/dev/null | wc -l | tr -d ' ')"
git log --oneline -5 2>/dev/null
gh pr view --json number,state,reviewDecision,url 2>/dev/null || echo "Pull request: none found (or gh unavailable)"
```

## If the request is empty: say where things stand and what to type next

Reply in at most six lines: where things stand, then the exact next thing to type. Pick the first that applies:
1. The Commands in AGENTS.md aren't filled in → `/setup-quality`
2. On the base branch with nothing in progress → `/do <describe what you want>`, with two short examples
3. Draft spec → "Run `/spec` again to finish and approve it"
4. Approved spec, work not finished → `/do build it` (or, to let it run on its own here: `/goal every acceptance criterion in <spec> has a passing test and the Full checks pass`)
5. Work on a branch, no pull request → `/do ship it`
6. Open pull request with review comments → `/do fix the review comments`
7. Otherwise → `/do <describe what you want>`, with two short examples

Stop there.

## Otherwise: choose one workflow

Pick the first row that fits.

| The request is | Workflow |
|---|---|
| A question about the code or the project, no change wanted | None: answer it, change nothing |
| "Build it", "continue", or work on the approved active spec | feature (the active spec) |
| Something new, or a change to a schema, public API, auth, payments, or several modules | spec |
| Something broken: an error, wrong output, a failing test, a crash | bugfix |
| Restructure or clean up without changing behavior | refactor |
| "Can we…", "would X work", "is it fast enough": a question only an experiment answers | spike |
| "Review this", "is this good" | spec-review (run the /spec-review skill) |
| "Check the plan", "critique the spec" | critique (run the /critique skill) |
| Open or update a pull request, "ship it", "I'm done" | ship: run the Full checks from AGENTS.md and `.claude/hooks/track-changes.sh size` (stop if over the limit), then run Claude Code's built-in /ship skill with the Skill tool; if it can't be run that way, tell me to type `/ship` |
| Review comments on the open pull request | address-review |
| Deploy, release, or roll back, asked for explicitly | release |
| "Remember this", "don't do that again", a correction to keep | learn |
| Install or re-detect tools, linters, checks | setup-quality |

Rules for choosing:
- A bug whose fix needs a design change (schema, public API, several modules) is spec, not bugfix.
- Small and clearly scoped (one function, a typo, a config value) can be bugfix or refactor; anything you can't finish in about one small pull request is spec.
- Never choose release unless the user asked to deploy, release or roll back.
- If the active spec is a draft, only spec (to finish it), spike, review, critique, a question or learn may run. For anything else, ask with AskUserQuestion: finish the plan first / drop it / run this in a background session instead.
- If two rows fit and the choice changes what gets built, ask with AskUserQuestion: one question, the two workflows as options with a one-line consequence each, your recommendation first. Without that tool, end with `NEEDS_INPUT:` naming both.

## Run in the background, if asked

When the request says "in the background", "in parallel" or "while I keep working", or the user picks that option:
- bugfix, refactor, spike or spec: ask with AskUserQuestion to confirm (a separate session uses its own tokens). Then start it in its own worktree, branched from the base branch, and tell the user its name:
  `claude --bg --worktree <short-kebab-name> --name <short-kebab-name> "/<workflow> <the request>"`
  The new session's worktree starts from the base branch on origin, so the kit must be pushed there for it to have the commands and rules. Check with `git fetch -q origin && git cat-file -e "$(git symbolic-ref -q --short refs/remotes/origin/HEAD)":.claude/skills/do/SKILL.md`; if that fails, say so (the setup PR isn't merged yet) and run the work here instead. Then subscribe to its idle notice (SendMessage with `notify_when_idle`) so you can tell the user when it finishes. They can watch and answer it with `claude agents`, or `claude attach <name>`.
- feature (an approved spec on this branch): a new worktree would not have this branch's work. Tell the user to send this session to the background with `/bg build it`, or to run it unattended from a terminal: `claude -p "/goal every acceptance criterion in <spec> has a passing test and the Full checks pass"`.

## Then follow it

1. Say in one line which workflow you chose and why, for example: "Bugfix: wrong output from existing code, fix fits one small PR."
2. For spec-review and critique, run that skill with the Skill tool; for ship, see its row above. For the others, read `.claude/skills/<workflow>/SKILL.md` and follow every step, with the user's request as its `$ARGUMENTS`.
3. If partway through the work turns out to need a different workflow (a bugfix that needs a design change), stop, say so, and name the command to run next.
4. End with the next thing the user should type, as a `/do …` line when there is one.
