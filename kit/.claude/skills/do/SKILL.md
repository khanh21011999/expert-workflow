---
name: do
description: The one command to remember. Say what you want in plain words; this picks one of the workflows (explain, audit, investigate, decide, spec, feature, breakdown, bugfix, hotfix, refactor, optimize, migrate, test, chore, spike, review, ship, release, learn), says which and why, and follows its pipeline. With no words, it shows where you are and what to type next.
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

Every request gets a workflow; there is no "none". Pick the first row that fits.

**Understand** (read-only: change no code, end by offering the next flow)

| The request is | Workflow |
|---|---|
| A question: how does X work, where is Y, why does Z | explain |
| Find problems to fix: audit, health check, "what should we clean up", "find dead code / slow spots / risks" | audit |
| Something behaves wrongly and the cause is unknown: "why is X slow", "why does Y fail sometimes" | investigate |
| Choose between options: "should we use A or B", "which approach" | decide |
| "Review this", "is this good" | spec-review (run the /spec-review skill) |
| "Check the plan", "critique the spec" | critique (run the /critique skill) |

**Change** (on a branch, tested, reviewed)

| The request is | Workflow |
|---|---|
| Production is broken now, users are affected | hotfix |
| "Build it", "continue", or work on the approved active spec | feature (the active spec) |
| Something new, or a change to a schema, public API, auth, payments, or several modules | spec |
| A big initiative that is several specs: "rebuild X", "plan the Q3 work" | breakdown |
| Something broken with a known or findable cause: an error, wrong output, a failing test, a crash | bugfix |
| Restructure or clean up without changing behavior | refactor |
| Make it faster, smaller or cheaper | optimize |
| Upgrade a dependency, framework or runtime, or move to a new API | migrate |
| Add or improve tests for existing code | test |
| Docs, config, CI, tooling, scripts: no product behavior change | chore |
| "Can we…", "would X work": a question only an experiment answers | spike |

**Deliver**

| The request is | Workflow |
|---|---|
| Open or update a pull request, "ship it", "I'm done" | ship (below) |
| Review comments on the open pull request | address-review |
| Deploy, release, or roll back, asked for explicitly | release |
| "Remember this", "don't do that again", a correction to keep | learn |
| Install or re-detect tools, linters, checks | setup-quality |

Ship: run the Full checks from AGENTS.md and `.claude/hooks/track-changes.sh size` (stop and propose a split if over the limit); check that docs, CHANGELOG and API docs changed if public behavior did; then run Claude Code's built-in /ship skill with the Skill tool (it commits, pushes after my confirmation, and opens the pull request). If it can't be run that way, tell me to type `/ship`.

Rules for choosing:
- Never answer "no workflow". A request that is only a question is explain; one that is unclear gets a question (below), not a guess.
- Read-only flows (explain, audit, investigate, decide, spec-review, critique) never edit code. They end by naming the flow that would act on what they found.
- A bug whose fix needs a design change (schema, public API, several modules) is spec, not bugfix. A bug with an unknown cause starts with investigate; a bug in production right now is hotfix.
- Small and clearly scoped (one function, a typo, a config value) can be bugfix, refactor or chore; anything you can't finish in about one small pull request is spec, and several specs is breakdown.
- Never choose release or hotfix's deploy steps unless the user asked to deploy, release or roll back, or production is broken.
- If the active spec is a draft, only spec (to finish it), a read-only flow, spike or learn may run. For anything else, ask with AskUserQuestion: finish the plan first / drop it / run this in a background session instead.
- If `git status` shows uncommitted changes and the chosen flow starts a branch or reviews code, ask with AskUserQuestion whether that work is part of this request (include it / leave it out and work around it / commit it on its own first). Never stash or discard it yourself.
- If two rows fit and the choice changes what happens, ask with AskUserQuestion: one question, the two workflows as options with a one-line consequence each, your recommendation first. Without that tool, ask in plain words, naming both.

## Run in the background, if asked

When the request says "in the background", "in parallel" or "while I keep working", or the user picks that option:
- Any flow that works on its own branch (bugfix, refactor, optimize, migrate, test, chore, spike, spec) or only reads (audit, investigate, explain, breakdown): ask with AskUserQuestion to confirm (a separate session uses its own tokens). Then start it in its own worktree, branched from the base branch, and tell the user its name:
  `claude --bg --worktree <short-kebab-name> --name <short-kebab-name> "/<workflow> <the request>"`
  The new session's worktree starts from the base branch on origin, so the kit must be pushed there for it to have the commands and rules. Check with `git fetch -q origin && git cat-file -e "$(git symbolic-ref -q --short refs/remotes/origin/HEAD)":.claude/skills/do/SKILL.md`; if that fails, say so (the setup PR isn't merged yet) and run the work here instead. Then subscribe to its idle notice (SendMessage with `notify_when_idle`) so you can tell the user when it finishes. They can watch and answer it with `claude agents`, or `claude attach <name>`.
- feature (an approved spec on this branch): a new worktree would not have this branch's work. Tell the user to send this session to the background with `/bg build it`, or to run it unattended from a terminal: `claude -p "/goal every acceptance criterion in <spec> has a passing test and the Full checks pass"`.

## Then follow it

1. Say in one line which workflow you chose and why, for example: "Bugfix: wrong output from existing code, fix fits one small PR."
2. For spec-review and critique, run that skill with the Skill tool; for ship, see its row above. For the others, read `.claude/skills/<workflow>/SKILL.md` and follow every step, with the user's request as its `$ARGUMENTS`.
3. If partway through the work turns out to need a different workflow (a bugfix that needs a design change), stop, say so, and name the command to run next.
4. End with the next thing the user should type, as a `/do …` line when there is one.
