---
name: do
description: The one command to remember. Say what you want in plain words; this picks the right workflow (plan, feature, bugfix, refactor, spike, ship, review, release, learn) and follows it. With no words, it shows where you are and what to type next.
disable-model-invocation: true
---
Request: $ARGUMENTS

You pick the workflow for this request and then follow it exactly. The user only remembers this one command, so they rely on you to choose well and say what you chose.

## If the request is empty: show where things stand

Gather, without changing anything:
- The current branch, and whether it is protected (`.claude/quality.conf` PROTECTED_BRANCHES).
- The active spec (`.claude/.state/active-spec`) and its status: run `bash -c 'source .claude/hooks/lib.sh && kit_init && s=$(active_spec) && echo "$s $(spec_status "$s")"'`.
- `git status --short`, commits ahead of BASE_BRANCH, and whether a pull request is open for this branch (`gh pr view` if gh works).
- Whether setup is done (SETUP_VERIFIED in quality.conf, any `<FILL` left in CLAUDE.md).

Then reply in at most six lines: where things stand, and the exact next thing to type. Use this order to choose the next step:
1. Setup not verified → `/setup-quality`
2. Draft spec → "Read specs/<name>.md, then run in your own terminal: `scripts/approve-spec.sh specs/<name>.md`"
3. Approved spec with unfinished tasks → `/do build it`
4. Work on a branch, checks done, no pull request → `/do ship it`
5. Open pull request with review comments → `/do fix the review comments`
6. Nothing in progress → `/do <describe what you want>`, with two short examples.

Stop there.

## Otherwise: choose one workflow

Read the request and pick the first row that fits.

| The request is | Workflow |
|---|---|
| A question about the code or the project, no change wanted | None: answer it, change nothing |
| "Build it", "continue", or work on the approved active spec | feature (pass the active spec path) |
| Something new, or a change to a schema, public API, auth, payments, or several modules | plan |
| Something broken: an error, wrong output, a failing test, a crash | bugfix |
| Restructure or clean up without changing behavior | refactor |
| "Can we…", "would X work", "is it fast enough": a question only an experiment answers | spike |
| Open or update a pull request, "ship it", "I'm done" | ship |
| Review comments on the open pull request | address-review |
| Deploy, release, or roll back, asked for explicitly | release |
| "Remember this", "don't do that again", a correction to keep | learn |
| Install or re-detect tools, linters, checks | setup-quality |

Rules for choosing:
- A bug whose fix needs a design change (schema, public API, several modules) is plan, not bugfix.
- Small and clearly scoped (one function, a typo, a config value) can be bugfix or refactor; anything you cannot finish in about one small pull request is plan.
- Never choose release unless the user asked to deploy, release or roll back.
- If the active spec is a draft, the only allowed workflows are plan (to keep working on that spec), spike, a question, or learn. For anything else, say the draft spec must be approved or dropped first and end with `NEEDS_INPUT:`.
- If two rows fit and the choice changes what gets built, ask: end with `NEEDS_INPUT:` naming the two options in one line each.

## Then follow it

1. Say in one line which workflow you chose and why, for example: "Bugfix: wrong output from existing code, fix fits one small PR."
2. Read `.claude/skills/<workflow>/SKILL.md` and follow every step in it, with the user's request as its `$ARGUMENTS` (for feature, the active spec path).
3. If partway through the work turns out to need a different workflow (a bugfix that needs a design change), stop, say so, and name the command to run next.
4. End with the next thing the user should type, as a `/do …` line when there is one.
