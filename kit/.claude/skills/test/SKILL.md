---
name: test
description: Add or improve tests for existing code - find untested behavior and risky paths, write behavior tests that can fail, measure coverage before and after, never change product code to suit a test without saying so.
argument-hint: "<code or area to test, e.g. 'billing module'>"
disable-model-invocation: true
---
Add tests: $ARGUMENTS

1. Branch and baseline
   - If you are on the base branch, `git switch -c test/<short-kebab-name>`.
   - Measure current coverage for the area, if the project has a coverage tool, and note it.

2. Find what matters
   - List the area's behaviors and risky paths: public functions and endpoints, error handling, edge cases (empty, limits, invalid input, time zones, concurrency), and recent bug fixes without a regression test. Use git log to see what breaks here most.
   - Rank by risk (how bad a bug would be, times how likely), and test the top of the list first.

3. Write the tests
   - Follow the project's existing test style, helpers and folders. Test behavior through public interfaces, not implementation details. One reason to fail per test, clear names, deterministic (no real time, network or randomness without control).
   - Build test data with builders or factories, not large shared fixtures.

4. Prove each test can fail
   - For each new test, briefly break the behavior it covers (or invert its assertion) and see it fail, then restore. A test that can't fail is removed.
   - If a test reveals a real bug, don't fix it here: mark it as a known failure only if the project has a convention for that, and hand it to /bugfix.

5. Verify and review
   - Run the Checks command from AGENTS.md; measure coverage again.
   - Run /spec-review with "tests for <area>" as its focus; fix blocker and major findings.
   - Report: behaviors now covered, coverage before and after, bugs found (with the next `/do fix …` line), and the next step: `/do ship it`.
