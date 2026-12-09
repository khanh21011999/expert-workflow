---
name: bugfix
description: Fix a bug at its root cause like a senior engineer - branch, reproduce with a failing test, smallest fix, regression test.
disable-model-invocation: true
---
Fix this bug: $ARGUMENTS

For a bug whose fix needs a design change (schema, public API, several modules), stop and suggest /plan instead.

1. Branch: if you are on a protected branch, `git switch -c fix/<short-kebab-name>`.

2. Reproduce
   - Find the smallest way to reproduce it. Write a failing test that shows the bug. Run it and confirm it fails.
   - If you cannot reproduce it, end with `NEEDS_INPUT:` and report what you tried and what you need (logs, data, steps).

3. Find the root cause
   - Form a hypothesis, test it (logging, a debugger, a narrower test), and repeat. Check git log and blame for when and why the code got this way.
   - Explain the root cause in two or three sentences before changing anything.

4. Fix
   - Make the smallest change that fixes the root cause. No unrelated cleanup.
   - Remove any temporary debugging code.
   - Search for the same mistake elsewhere and list where it occurs.
   - Commit: the regression test and fix together, message explaining the root cause.

5. Verify
   - The regression test passes. Typecheck, lint, the full test suite and `scripts/quality-gate.sh` pass.

6. Review and report
   - Give the reviewer subagent the bug description and the FULL output of `scripts/pr-diff.sh` (the whole pull request). Fix blocker and major findings; at most 2 review rounds.
   - Report: root cause, the fix, the regression test, verification output, other places with the same problem.
