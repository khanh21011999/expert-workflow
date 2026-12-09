---
name: feature
description: Implement an approved spec like a senior engineer - branch, tests first, small checkpoint commits, progress notes, verification and up to 3 review rounds.
disable-model-invocation: true
---
Implement the approved spec. Extra instructions: $ARGUMENTS

0. Check the gate
   - Read .claude/.state/active-spec and the spec it names. If there is no active spec, or it is not approved (the session-start note says so, and the hooks block code edits), stop and tell me to run /plan first, or to re-approve a spec that changed after approval (or /bugfix for a bug). End with `NEEDS_INPUT:`.
   - Read CLAUDE.md and the whole spec before writing anything. The spec is the contract: build what it says, nothing more.
   - Make sure you are on the feature branch, not a protected branch.
   - If the spec splits delivery into several PRs, implement only the next PR's scope.

1. Progress notes
   - Keep specs/<name>.progress.md: the task list with status, decisions made while coding, anything surprising, and what's next. Update it after every task. Re-read it and the spec when you resume or after context compaction.

2. Acceptance tests first
   - Write one test per acceptance criterion, following the test plan. Run them and confirm each fails for the right reason (missing behavior, not a typo).

3. Implement the tasks in order
   - After each task: run its check, then make a checkpoint commit with a clear message (imperative summary, then why). Keep refactors in separate commits from behavior changes.
   - Search for and update every affected caller, type, test, config and doc (S30.3).
   - Add the logs, metrics, docs, configuration entries and migrations the spec's non-functional section requires.
   - If the spec turns out to be wrong or incomplete, stop and explain with `NEEDS_INPUT:`. Do not change the approved spec yourself.

4. Verify
   - Run typecheck, lint and the full test suite, then `scripts/quality-gate.sh` (architecture, duplication, secrets, audit, coverage, PR size, docs).
   - Run the app or the affected flow if possible.
   - Read your own full diff: `scripts/pr-diff.sh` (the whole pull request). Remove anything the spec did not ask for.

5. Review loop (at most 3 rounds)
   - Give the reviewer subagent the spec and the FULL output of `scripts/pr-diff.sh` (the whole pull request, including earlier sessions). If the change touches auth, payments, user data, external input or infrastructure, run the reviewer a second time focused only on S14 and S16 (security and privacy), tracing every external input to where it is used.
   - Fix every blocker and major finding at its root cause, re-run the checks, commit, and review again with a fresh `scripts/pr-diff.sh`.
   - If you disagree with a finding, don't change the code: note it and your reason for me.
   - Stop after 3 rounds. If blocker or major findings remain, end with `NEEDS_INPUT:` listing them.

6. Report
   - A table: acceptance criterion → test → passing.
   - What changed (files and why), the verification commands with their output, the standard sections the reviewer checked, minor findings not fixed and why, assumptions, risks.
   - I will read the diff and run /ship.
