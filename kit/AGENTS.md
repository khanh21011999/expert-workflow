# Project: <FILL: name>

<FILL: One sentence: what this project does, who uses it, and what matters most to them.>

# Commands
Filled by /setup-quality, which runs each one to confirm it works.
- Install: <FILL: command>
- Run app: <FILL: command>
- Run one test file: <FILL: command>
- Checks (run after every change, before saying done): <FILL: command, e.g. pnpm typecheck && pnpm lint && pnpm test>
- Full checks (before a pull request; CI runs the same): <FILL: command, e.g. the checks plus coverage, secrets scan, dependency audit>
- Format: <FILL: command>
- Deploy (used by /release): <FILL: command, or "none: deploys happen through CI">
- Base branch: <FILL: main>
- Pull request size limit: 400 changed lines, lock files excluded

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
Work the way a senior engineer on this team would. The full standard is .claude/skills/engineering-standards/SKILL.md (S1–S32); the reviewers apply all of it. This file is shared by every coding agent; the slash commands and tools named below are Claude Code's.
- Instruction priority: my explicit instruction → the approved spec → this file and .claude/rules → existing code conventions → the engineering standard. When they conflict, ask.
- When I ask for work without a slash command, choose and follow a workflow exactly as .claude/skills/do/SKILL.md describes, and say which one you chose.
- Features and larger changes start with /spec, which works in plan mode: nothing is edited until I approve the plan. The approved spec (specs/<name>.md, `Status: approved`) is the contract; don't change it without asking me.
- Unsure whether an approach works? /spike first; spike code is never shipped.
- Questions, audits, investigations and decisions (/explain, /audit, /investigate, /decide) change no code: report with file:line evidence, then let me pick what to act on.
- Always work on a branch. Commit small, working steps with clear messages. Keep pull requests under the size limit above; split bigger work. Never work on the base branch.
- On long tasks keep specs/<name>.progress.md current and re-read it when you resume.
- Read the code around a change and follow its patterns. Search for an existing helper before writing one.
- Change only what the task needs. Update every caller, test, doc and config a change affects.
- Keep the diff to the task: don't reformat, rename or reorder code you didn't need to touch, and edit files rather than rewriting them whole.
- Never present a stub, mock or fake as a working implementation; say plainly what isn't real yet.
- Only use library APIs you have confirmed exist in the installed version.
- Never skip, delete or weaken a test to make it pass. Fix the code.
- Ask before: new dependencies, schema changes, public API changes, deleting files, anything irreversible.
- When you need a decision from me, ask with the AskUserQuestion tool: 1 to 4 multiple-choice questions, recommended option first, then continue with my answer. Where it isn't available (an unattended `-p` run) or I don't answer, or when you are blocked or stuck after 2 to 3 attempts, stop and ask me in plain words what you need, and say whether the checks currently pass. Never stop with unfinished work without that line.
- Reviews go through /spec-review and plan critiques through /critique: they run the read-only subagents with the full diff or spec loaded, and wait for the result. `.claude/hooks/track-changes.sh files` lists what this session changed; `diff` and `branch` show it. Use Explore subagents in parallel for broad codebase research, so your own context stays on the task.
- Other sessions may be working in .claude/worktrees/. Never edit files there from this session; message that session (SendMessage) if it needs to know something.

# Without Claude Code
Other coding agents read this file too, without Claude Code's commands, reviewers and finish check. For them:
- Features: write the spec in specs/<name>.md from specs/TEMPLATE.md with `Status: draft`, and wait until I approve it before writing code.
- Before saying done: run the Checks command and show its output; then review your own diff against .claude/skills/engineering-standards/SKILL.md (S1–S32) and fix blockers and major problems.
- Before a pull request: run the Full checks. CI runs them too, and nothing merges without a green run and my approval.

# Definition of done
- Every acceptance criterion in the spec has a passing test.
- The Checks command passes after the last change; before a pull request, the Full checks command passes too. Report the commands and their output.
- /spec-review found no blocker or major issue in the whole pull request.
- No slop, weakened tests, suppressed checks or leftover debug code. Linter rules and test settings are never loosened to make something pass.
- Docs, CHANGELOG, config examples and observability updated where the change needs them.
- Pull request descriptions map each acceptance criterion to its test. Ship with Claude Code's built-in /ship once the Full checks pass.
- Final report: what changed, commands run with output, assumptions, what you did not do, risks. No adjectives like "robust" or "comprehensive".

# Gotchas
- <FILL: Things that surprised Claude or a new developer>
