---
name: breakdown
description: Break a big initiative into a sequence of small, shippable pieces - goals and constraints, research, slices by dependency and risk, an order the user approves, saved as a plan (and issues if wanted).
argument-hint: "<the initiative, e.g. 'rebuild notifications'>"
disable-model-invocation: true
---
Break down: $ARGUMENTS

This flow plans; it writes no code. The only files you write are the plan (and issues, if I ask).

1. Goals and constraints
   - Restate the outcome in two sentences. Ask with AskUserQuestion for what you can't infer: deadline, must-haves versus nice-to-haves, what must keep working throughout.

2. Research
   - Map the current system the initiative touches with parallel Explore subagents: modules, data, external dependencies, callers.
   - Note the risky unknowns; each one becomes a /spike early in the plan.

3. Slice
   - Cut the work into thin vertical slices, each delivering something usable or removing risk, each about one spec and one to three small PRs. Prefer slices that can ship behind a flag.
   - For each: goal, rough size (S, M, L), dependencies, risk, and the flow that will build it (/spec, /refactor, /migrate, /spike).

4. Order
   - Order by dependency, then risk first (spikes and risky slices early), then value. Mark what can run in parallel.
   - Run /critique with the plan as its argument and adjust.

5. Approve and save
   - Show the ordered plan and ask with AskUserQuestion to approve it or change it.
   - Save it as docs/plans/<short-name>.md (a table: order, slice, goal, size, depends on, flow), and commit it.
   - If I want issues, create one per slice with `gh issue create`, after showing me the list.

6. Hand off
   - Name the first step as a `/do …` line (usually the first spike or `/do spec <first slice>`).
