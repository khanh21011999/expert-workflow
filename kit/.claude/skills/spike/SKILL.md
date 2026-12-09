---
name: spike
description: Time-boxed throwaway prototype to answer one technical question before planning. The code is never merged.
argument-hint: "<the one question to answer>"
disable-model-invocation: true
---
Spike to answer this question: $ARGUMENTS

A spike buys knowledge, not code. Its code is thrown away.

1. Frame it
   - State the one question to answer, what "answered" looks like, and the time box (default: 30 tool calls).
   - Create a throwaway branch: `git switch -c spike/<short-kebab-name>`. Spike code is never merged, so the usual quality bar doesn't apply to it; the write-up is what counts.

2. Prototype
   - Write the least code that answers the question: call the library, measure the query, try the integration.
   - Measure rather than guess when the question is about performance.
   - Stop at the time box even if unfinished; an unanswered question is a finding too.

3. Write up
   - Write docs/spikes/<name>.md: the question, what you tried, the evidence (numbers, output, errors), the answer, and the recommendation for the real design, including risks found.
   - Commit the write-up and the prototype on the spike branch so the evidence is kept.

4. Hand over
   - Summarize the answer and recommendation in a few lines. Ask with AskUserQuestion what to do next (recommended first, usually /spec using the findings; or another spike; or drop the idea), or end with `NEEDS_INPUT:` where that tool isn't available.
   - Never merge or ship spike code. The real implementation starts fresh from the plan.
