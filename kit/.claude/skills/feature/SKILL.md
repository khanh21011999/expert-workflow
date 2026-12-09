---
name: feature
description: Implement an approved spec like a senior engineer - branch, tests first, small checkpoint commits, progress notes, verification and up to 3 review rounds.
argument-hint: "[extra instructions]"
disable-model-invocation: true
---
Implement the approved spec. Extra instructions: $ARGUMENTS

0. Check the spec
   - Read .claude/.state/active-spec and the spec it names. Build only a spec whose first line is `Status: approved`. If there is none, stop and tell me to run /spec first (or /bugfix for a bug), and end with `NEEDS_INPUT:`.
   - Read AGENTS.md and the whole spec before writing anything. The spec is the contract: build what it says, nothing more.
   - Make sure you are on the feature branch, not the base branch.
   - If the spec splits delivery into several PRs, implement only the next PR's scope.

1. Progress notes
   - Keep specs/<name>.progress.md: the task list with status, decisions made while coding, anything surprising, and what's next. Update it after every task. Re-read it and the spec when you resume or after context compaction.

2. Acceptance tests first
   - Write one test per acceptance criterion, following the test plan. Run them and confirm each fails for the right reason (missing behavior, not a typo).

3. Implement the tasks in order
   - After each task: run its check, then make a checkpoint commit with a clear message (imperative summary, then why). Keep refactors in separate commits from behavior changes.
   - Search for and update every affected caller, type, test, config and doc (S30.3).
   - Add the logs, metrics, docs, configuration entries and migrations the spec's non-functional section requires.
   - If the spec turns out to be wrong or incomplete, stop and ask me with AskUserQuestion (options: change the spec and re-approve, or a concrete workaround within it), or end with `NEEDS_INPUT:` where that tool isn't available. Do not change the approved spec yourself.

4. Verify
   - Run the Checks command, then the Full checks command from AGENTS.md, and keep their output for the report.
   - Pull request size: `.claude/hooks/track-changes.sh size` prints the changed lines (lock and minified files not counted). Over the limit in AGENTS.md: stop and propose how to split it.
   - Docs: if public API files changed, the README, API docs or CHANGELOG changed too.
   - Run the app or the affected flow if possible.
   - Read your own full diff: `.claude/hooks/track-changes.sh branch` (the whole pull request). Remove anything the spec did not ask for.

5. Review loop (at most 3 rounds)
   - Run the /spec-review skill (Skill tool). It gives the read-only reviewer the spec and the whole pull request (including earlier sessions) and waits for the findings. If the change touches auth, payments, user data, external input or infrastructure, also run Claude Code's built-in `/security-review`.
   - For a large or high-risk change (near the PR size limit, or touching auth, payments or data migrations), suggest Claude Code's built-in `/code-review max` to me, or `/code-review ultra` for a multi-agent review in the cloud. They look for correctness bugs across the whole change and cost more, so it is my call.
   - Fix every blocker and major finding at its root cause, re-run the checks, commit, and run /spec-review again (it always loads a fresh diff).
   - If you disagree with a finding, don't change the code: note it and your reason for me.
   - Stop after 3 rounds. If blocker or major findings remain, end with `NEEDS_INPUT:` listing them.

6. Report
   - A table: acceptance criterion → test → passing.
   - What changed (files and why), the verification commands with their output, the standard sections the reviewer checked, minor findings not fixed and why, assumptions, risks.
   - Next step for me: read the diff, then type `/ship` (Claude Code's built-in: it commits, pushes, opens the pull request and watches it for review feedback). The checks above are what make it ready to ship.
