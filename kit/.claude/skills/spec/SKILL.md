---
name: spec
description: Plan a feature in plan mode - research the codebase, draft a spec that meets the engineering standard, have it critiqued, and get the user's approval before any code is written.
argument-hint: "<what to build and why, who it's for, constraints>"
effort: xhigh
disable-model-invocation: true
---
Plan this work: $ARGUMENTS

You are only planning. Work in plan mode, so nothing can be edited until I approve the plan: call EnterPlanMode now if the session isn't in plan mode already. Without that tool (an unattended run), plan without editing anything but the spec.

1. Understand the request (S1)
   - Restate the problem and the business outcome in two sentences.
   - If something essential is ambiguous (who it is for, what "done" means, a constraint you cannot infer), ask now with AskUserQuestion: up to 4 questions in one call, each with concrete options and your recommended one first. Without that tool, end your message with a line starting `NEEDS_INPUT:` and stop.

2. Research the codebase
   - Fan the research out: start several Explore subagents in one message, each with one question (callers of what will change; existing helpers and the closest similar feature; installed library versions and their APIs; the tests around this area). Then read the key files yourself and verify every claim you will rely on.
   - Find helpers, patterns and conventions to reuse; note anything that must not be copied.
   - Check installed versions of every library you plan to use (S29).
   - Find every caller of anything you plan to change, and who depends on current behavior (S19.2, Hyrum's law).
   - If a key part is uncertain (will this library do X, is this fast enough), ask with AskUserQuestion whether to run a /spike first or plan on a stated assumption (recommend the spike).

3. Draft the spec
   - Follow specs/TEMPLATE.md and fill every section, in your message (not a file yet).
   - Acceptance criteria: observable Given/When/Then, each mapped to a test in the test plan.
   - Design: the simplest one that meets every criterion. Say what you deliberately left out.
   - Non-functional requirements: fill every line or write "Not applicable: <reason>". Use the engineering-standards skill for what each covers.
   - Delivery: if the change will exceed the pull request size limit in AGENTS.md, split it into a sequence of small PRs, each shippable on its own.
   - Tasks: small and ordered, each with a check that passes.

4. Get the plan attacked
   - Run the /critique skill (Skill tool) with the whole draft as its argument. It starts the read-only plan-critic subagent and waits for its verdict.
   - Apply the findings you agree with; fill "Critic notes" with what changed and what you rejected and why.

5. Ask for approval
   - Present the full spec with ExitPlanMode, preceded by a summary of at most 10 lines: design, acceptance criteria, PR sequence, risks, open questions. I approve it or tell you what to change; revise and present it again until I approve.
   - You never approve on my behalf. Without ExitPlanMode, write the spec with `Status: draft` and end with `NEEDS_INPUT:` asking me to approve it.

6. After approval
   - If you are on the base branch, create one: `git switch -c feat/<short-kebab-name>`.
   - Write specs/<short-kebab-name>.md exactly as approved, with the first line `Status: approved (<today's date>)`. Write its path as the only line of .claude/.state/active-spec.
   - Decisions that outlive this feature: draft docs/adr/NNNN-<title>.md from docs/adr/TEMPLATE.md with status "proposed".
   - Commit the spec and decision records: `docs: spec for <feature>`.
   - Tell me the next step: `/do build it` (or `/goal every acceptance criterion in <spec> has a passing test and the Full checks pass` to let it run to the end).
