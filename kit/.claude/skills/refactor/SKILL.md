---
name: refactor
description: Refactor code safely without changing its behavior.
disable-model-invocation: true
---
Refactor: $ARGUMENTS

For a refactor across many modules or with public API changes, stop and suggest /plan instead.

1. Branch: if you are on a protected branch, `git switch -c refactor/<short-kebab-name>`.

2. Protect behavior first
   - Check that tests cover the code you will change. If they don't, write characterization tests that pin down its current behavior, run them, and commit them separately.
   - Before removing anything that looks strange, find out why it exists (git blame, callers, comments) (S27.2).

3. Plan
   - State the goal (what gets simpler, measured how: lines, complexity, duplication) and the steps. End with `NEEDS_INPUT:` and wait for my approval.

4. Change in small steps
   - One mechanical step at a time (rename, extract, move, inline). Run the tests after each step and commit it.
   - Behavior stays identical. Do not mix in features or bug fixes; list any bugs you find instead.
   - Do not delete or loosen assertions; the Stop hook blocks weakened tests.

5. Verify and report
   - Typecheck, lint, the full test suite and `scripts/quality-gate.sh` pass.
   - Give the reviewer subagent the goal and the FULL output of `scripts/pr-diff.sh`.
   - Report: what got simpler (with the numbers), the verification output, bugs found but not fixed.
