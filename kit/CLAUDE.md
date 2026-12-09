# Project: <FILL: name>

<FILL: One sentence: what this project does, who uses it, and what matters most to them.>

# Commands
Filled by /setup-quality from .claude/quality.conf.
- Install: <FILL: command>
- Run app: <FILL: command>
- Run one test file: <FILL: command>
- All tests: <FILL: command>
- Typecheck: <FILL: command>
- Lint: <FILL: command>
- Format: <FILL: command>
- Deploy (used by /release): <FILL: command, or "none: deploys happen through CI">

# Architecture
- <FILL: Layers and the direction of dependencies, e.g. src/domain → src/application → src/infrastructure>
- <FILL: Where new features go>
- <FILL: Rules between layers>

# Conventions
- <FILL: Error handling helper>
- <FILL: Logger, and what must never be logged>
- <FILL: Data rules: money type, time zone, IDs>
- <FILL: Patterns NOT to copy, e.g. src/legacy/>

# How to work here
Work the way a senior engineer on this team would. The full standard is the engineering-standards skill (S1–S32); the reviewers apply all of it.
- Instruction priority: my explicit instruction → the approved spec → this file and .claude/rules → existing code conventions → the engineering standard. When they conflict, ask.
- When I ask for work without a slash command, choose and follow a workflow exactly as .claude/skills/do/SKILL.md describes, and say which one you chose.
- Features and larger changes start with /plan. A hook blocks code edits while the active spec is a draft; the approved spec is the contract.
- Unsure whether an approach works? /spike first; spike code is never shipped.
- Always work on a branch. Commit small, working steps with clear messages. Keep pull requests under the size limit in .claude/quality.conf; split bigger work.
- On long tasks keep specs/<name>.progress.md current and re-read it when you resume.
- Read the code around a change and follow its patterns. Search for an existing helper before writing one.
- Change only what the task needs. Update every caller, test, doc and config a change affects.
- Only use library APIs you have confirmed exist in the installed version.
- Never skip, delete or weaken a test to make it pass. Fix the code.
- Ask before: new dependencies, schema changes, public API changes, deleting files, anything irreversible.
- When you need a decision from me, are blocked, or are stuck after 2 to 3 attempts, end your message with a line starting `NEEDS_INPUT:`, and say whether the checks currently pass. That is the only way to stop with unfinished work.

# Definition of done
- Every acceptance criterion in the spec has a passing test.
- scripts/run-checks.sh and scripts/quality-gate.sh pass (the Stop hook enforces the first).
- No slop, weakened tests, suppressed checks or leftover debug code.
- Docs, CHANGELOG, config examples and observability updated where the change needs them.
- Final report: what changed, commands run with output, assumptions, what you did not do, risks. No adjectives like "robust" or "comprehensive".

# Gotchas
- <FILL: Things that surprised Claude or a new developer>
