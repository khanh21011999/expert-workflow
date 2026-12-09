---
name: refactor
description: Refactor code safely without changing its behavior.
argument-hint: "<what gets simpler and why>"
disable-model-invocation: true
---
Refactor: $ARGUMENTS

For a refactor across many modules or with public API changes, stop and suggest /spec instead.

1. Branch: if you are on the base branch, `git switch -c refactor/<short-kebab-name>`.

2. Protect behavior first
   - Check that tests cover the code you will change. If they don't, write characterization tests that pin down its current behavior, run them, and commit them separately.
   - Before removing anything that looks strange, find out why it exists (git blame, callers, comments) (S27.2).

3. Plan
   - State the goal (what gets simpler, measured how: lines, complexity, duplication) and the steps. Ask me to approve with AskUserQuestion (approve / change the plan / stop), or ask in plain words where that tool isn't available.

4. Change in small steps
   - One mechanical step at a time (rename, extract, move, inline). Run the tests after each step and commit it.
   - Behavior stays identical. Do not mix in features or bug fixes; list any bugs you find instead.
   - Do not delete or loosen assertions; the reviewer treats weakened tests as a blocker.

5. Verify and report
   - The Checks command from AGENTS.md passes. Keep the output for the report.
   - Run the /spec-review skill (Skill tool) with the goal as its focus, for example `/spec-review behavior-preserving refactor: split invoice.ts`. Fix blocker and major findings.
   - Report: what got simpler (with the numbers), the verification output, bugs found but not fixed.
   - Next step: `/do ship it`.
