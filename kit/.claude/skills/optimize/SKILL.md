---
name: optimize
description: Make something measurably faster or cheaper - target and budget first, a baseline, profile, one change at a time, measure again, keep only what the numbers support.
argument-hint: "<what is slow or expensive, and the target if known>"
disable-model-invocation: true
---
Optimize: $ARGUMENTS

No claim without numbers: every change is measured before and after, the same way.

1. Target and budget
   - Restate what is slow or costly and for whom. Ask with AskUserQuestion for the target if none is given (for example p95 under 200 ms, memory under 512 MB), and whether readability may be traded for speed.

2. Branch and baseline
   - If you are on the base branch, `git switch -c perf/<short-name>`.
   - Write a repeatable measurement: a benchmark, a load script or a timed test with realistic data sizes. Run it several times; record the median and spread as the baseline.

3. Profile
   - Find where the time or memory actually goes (a profiler, query plans with EXPLAIN, timing logs). Optimize the hotspot, not a guess. List the top candidates with their share of the cost.

4. One change at a time
   - Make one change, run the checks, measure again the same way.
   - Keep it only if the gain is real (beyond the noise) and the code stays correct; otherwise revert it. Commit each kept change with its numbers in the message.
   - Stop when the target is met, or when the remaining gains need a design change (then suggest /spec).

5. Protect the gain
   - Add a test or benchmark that would show a regression, where the project supports it.
   - Run the Checks command from AGENTS.md.

6. Review and hand off
   - Run /spec-review with "performance change" as its focus; fix blocker and major findings.
   - Report a before/after table (metric, baseline, result, change), what you tried and reverted, and the next step: `/do ship it`.
