---
name: decide
description: Make a technical decision like a senior engineer - constraints first, 2 to 3 real options with trade-offs, a critique, a recommendation, the user's choice recorded as an ADR.
argument-hint: "<the decision, e.g. 'Postgres or DynamoDB for events?'>"
disable-model-invocation: true
---
Decide: $ARGUMENTS

This flow produces a decision, not code. The only file you write is the decision record.

1. The question and constraints
   - Restate the decision in one line. Ask with AskUserQuestion for the constraints that change the answer and that you can't infer: scale, budget, team skills, deadlines, what must not change.

2. Research the options
   - Read how the codebase works today (parallel Explore subagents for wide questions). Check the current documentation of each candidate technology; never decide from memory about versions, limits or prices.

3. Options
   - Give 2 or 3 real options, always including "keep what we have" when it's viable. For each: how it would work here, what it costs (effort, money, operations), risks, what it rules out later, and how hard it is to reverse.
   - A table that compares them on the constraints from step 1.

4. Critique
   - Run the /critique skill with the options and your draft recommendation as its argument, and adjust.

5. Recommend and choose
   - Recommend one option in two sentences, with the main trade-off you accept. Ask with AskUserQuestion which to take (recommended first).

6. Record and hand off
   - Write docs/adr/NNNN-<title>.md from docs/adr/TEMPLATE.md with the chosen option, the alternatives and the reasons; status "accepted". Commit it.
   - Next step: `/do spec …` to plan the work the decision needs.
