---
name: plan
description: Research the codebase and write a spec (specs/<name>.md) that meets the engineering standard, before any code is written.
argument-hint: "<what to build and why, who it's for, constraints>"
effort: xhigh
disable-model-invocation: true
---
Plan this work: $ARGUMENTS

You are only planning. Do not edit any file except the spec, its decision records and .claude/.state/active-spec. A hook blocks code edits until a human approves the spec.

1. Understand the request (S1)
   - Restate the problem and the business outcome in two sentences.
   - If something essential is ambiguous (who it is for, what "done" means, a constraint you cannot infer), ask now with AskUserQuestion: up to 4 questions in one call, each with concrete options and your recommended one first. Without that tool, end your message with a line starting `NEEDS_INPUT:` and stop.

2. Branch
   - If you are on a protected branch, create one: `git switch -c feat/<short-kebab-name>`.

3. Research the codebase
   - Fan the research out: start several Explore subagents in one message, each with one question (callers of what will change; existing helpers and the closest similar feature; installed library versions and their APIs; the tests around this area). Then read the key files yourself and verify every claim you will rely on.
   - Read the code this work touches, the closest existing feature, and the tests around it.
   - Find helpers, patterns and conventions to reuse; note anything that must not be copied.
   - Check installed versions of every library you plan to use (S29).
   - Find every caller of anything you plan to change, and who depends on current behavior (S19.2, Hyrum's law).
   - If a key part is uncertain (will this library do X, is this fast enough), ask with AskUserQuestion whether to run a /spike first or plan on a stated assumption (recommend the spike). Without that tool, recommend the spike and stop with `NEEDS_INPUT:`.

4. Write the spec
   - Create specs/<short-kebab-name>.md from specs/TEMPLATE.md (read the template, write the new file with the edit tools) and fill every section. Keep `Status: draft`.
   - Write the spec path as the only line of .claude/.state/active-spec (allowed when no unapproved spec is active).
   - Acceptance criteria: observable Given/When/Then, each mapped to a test in the test plan.
   - Design: the simplest one that meets every criterion. Say what you deliberately left out.
   - Non-functional requirements: fill every line or write "Not applicable: <reason>". Use the engineering-standards skill for what each covers.
   - Delivery: if the change will exceed about 400 changed lines, split it into a sequence of small PRs, each shippable on its own.
   - Decisions that outlive this feature: draft docs/adr/NNNN-<title>.md from docs/adr/TEMPLATE.md with status "proposed".
   - Tasks: small and ordered, each with a check that passes.

5. Get the plan attacked
   - Run the /critique skill (Skill tool). It starts the read-only plan-critic subagent with the spec loaded and waits for its verdict.
   - Apply the findings you agree with; record in "Critic notes" what changed and what you rejected and why.

6. Hand over for approval
   - Summarize in at most 10 lines: design, acceptance criteria, PR sequence, risks, open questions.
   - End with a line starting `NEEDS_INPUT:` asking me to review the spec and approve it by running `scripts/approve-spec.sh` in my own terminal.
   - You cannot approve the spec yourself. Approval records the spec's exact content, so if you change it afterwards it becomes a draft again.
