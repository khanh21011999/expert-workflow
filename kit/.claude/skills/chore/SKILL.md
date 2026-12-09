---
name: chore
description: Small non-feature work - documentation, configuration, CI, tooling, scripts - on a branch, with only the checks that apply, reviewed when it touches config or CI.
argument-hint: "<the docs, config, CI or tooling change>"
disable-model-invocation: true
---
Chore: $ARGUMENTS

For changes that don't alter product behavior. If it turns out to change behavior, stop and suggest /bugfix, /refactor or /spec.

1. Branch
   - If you are on the base branch, `git switch -c chore/<short-kebab-name>`.

2. Change
   - Make the change, following the existing conventions of the files involved. Keep the diff to the task.
   - Anything that runs against production data or a live system (a one-off script, a data fix): show me exactly what will run and ask with AskUserQuestion before running it, and make it repeatable and reversible.

3. Check what applies
   - Documentation only: check links, commands and examples actually work.
   - Config, CI or build: run the Checks command from AGENTS.md, plus whatever exercises the change (a dry run of the workflow, the build).
   - Scripts: run them on a safe input first.

4. Review and hand off
   - Config, CI, build or security-relevant changes: run /spec-review with "config change" as its focus. Docs-only: read your own diff instead.
   - Report what changed and how you checked it, then the next step: `/do ship it`.
