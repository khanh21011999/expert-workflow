---
name: audit
description: Audit part of the codebase for cleanup, performance, test, security and design problems - parallel reviewers by focus, every finding verified, a ranked report saved, nothing changed until the user picks what to fix.
argument-hint: "<area to audit and what to look for, e.g. 'backend: cleanup and performance'>"
disable-model-invocation: true
---
Audit: $ARGUMENTS

This flow is read-only until I pick findings: change no code. The only file you write is the report.

1. Scope (ask first)
   - Ask with AskUserQuestion, in one call:
     - Which areas, if not clear from the request (offer the top-level modules you find).
     - Which focuses: dead code and cleanup, duplication, performance, tests, security, design and architecture (recommend the ones the request names, plus tests).
     - If `git status` shows uncommitted work: audit committed code only, or include the uncommitted work too.
   - Note the size of the scope (files, lines) so the report can say what was covered.

2. Fan out
   - Start one Explore subagent per focus and area in one message, in parallel. Give each: the scope, its one focus, the matching sections of .claude/skills/engineering-standards/SKILL.md, and this instruction: report findings as `[impact high|medium|low] [effort S|M|L] file:line: problem -> suggested fix`, only real problems, no style nits, nothing invented.
   - Useful evidence they can gather: unused exports and files, near-duplicate functions, N+1 queries and loops over I/O, missing indexes, untested branches in risky code, swallowed errors, outdated or vulnerable dependencies (run the project's audit tool if it has one).

3. Verify
   - Open each finding at its file and line yourself and confirm it is real. Drop the ones that aren't, and say how many you dropped.
   - Merge duplicates found by more than one subagent.

4. Rank and save
   - Rank by impact first, then effort (high impact and small effort first).
   - Write docs/audits/<YYYY-MM-DD>-<short-area>.md: scope and what was covered, a summary of the top 5, then a table per focus (impact, effort, file:line, problem, fix, suggested command). Commit it on its own (`docs: audit of <area>`), on a branch if you are on the base branch.

5. You pick
   - Show the top findings and ask with AskUserQuestion which to act on (several can be chosen; recommend the high-impact, small-effort ones).

6. Hand off
   - Group the chosen findings by the flow that fits: cleanup → /refactor, speed → /optimize, real bugs → /bugfix, missing tests → /test, anything needing a design change → /spec. One flow and one PR per group.
   - Name the commands to run, in order, as `/do …` lines. Start the first only if I say so.
