---
name: migrate
description: Upgrade a dependency, framework or runtime, or move to a new API, in small safe steps - read the breaking changes first, plan steps with the user, keep checks green after every step.
argument-hint: "<what to upgrade or migrate, and to which version>"
disable-model-invocation: true
---
Migrate: $ARGUMENTS

1. Target
   - Identify the current and target versions (from the lock file and the request). If the target isn't given, propose the latest stable one and ask.

2. Read before changing
   - Read the official changelog and migration guide for every version in between; list each breaking change and deprecation that affects this codebase, with the places it hits (search the code for each).
   - Check that the other dependencies support the target version. Note any official codemods.

3. Plan the steps
   - Order small steps, each leaving the code working and shippable: for example, fix deprecations on the old version first, then bump, then adopt new APIs. Big jumps go one major version at a time.
   - Say how to roll back each step. Ask with AskUserQuestion to approve the steps.

4. Each step
   - On a branch (`git switch -c chore/upgrade-<name>` if you are on the base branch), make one step, run codemods where they exist, fix what breaks at its root cause, and run the Checks command from AGENTS.md until green. Never skip or weaken tests to get there.
   - Commit each step separately. If a step grows past the PR size limit, make it its own pull request.

5. Review and hand off
   - Run /spec-review with "migration to <target>" as its focus; fix blocker and major findings.
   - Report: what changed per step, breaking changes handled, anything deferred, the rollback note, and the next step: `/do ship it`.
