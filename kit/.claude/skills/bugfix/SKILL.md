---
name: bugfix
description: Fix a bug at its root cause like a senior engineer - branch, reproduce with a failing test, smallest fix, regression test.
argument-hint: "<symptom, how to reproduce, logs>"
disable-model-invocation: true
---
Fix this bug: $ARGUMENTS

For a bug whose fix needs a design change (schema, public API, several modules), stop and suggest /spec instead.

1. Branch: if you are on the base branch, `git switch -c fix/<short-kebab-name>`.

2. Reproduce
   - Find the smallest way to reproduce it. Write a failing test that shows the bug. Run it and confirm it fails.
   - If you cannot reproduce it, stop and tell me what you tried and what you need (logs, data, steps).

3. Find the root cause
   - Form a hypothesis, test it (logging, a debugger, a narrower test), and repeat. Check git log and blame for when and why the code got this way.
   - Explain the root cause in two or three sentences before changing anything.

4. Fix
   - Make the smallest change that fixes the root cause. No unrelated cleanup.
   - Remove any temporary debugging code.
   - Search for the same mistake elsewhere and list where it occurs.
   - Commit: the regression test and fix together, message explaining the root cause.

5. Verify
   - The regression test passes, and the Checks command from AGENTS.md passes. Keep the output for the report.

6. Review and report
   - Run the /spec-review skill (Skill tool) with the bug in one line as its focus, for example `/spec-review fix for: checkout total wrong with coupon + gift card`. It loads the whole pull request itself. Fix blocker and major findings; at most 2 review rounds.
   - Report: root cause, the fix, the regression test, verification output, other places with the same problem.
   - Next step: `/do ship it`.
