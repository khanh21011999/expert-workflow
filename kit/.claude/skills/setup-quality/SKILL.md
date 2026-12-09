---
name: setup-quality
description: Inspect this project and set up its real quality tools - the AGENTS.md commands, linter anti-slop rules, architecture rules and CI - for its language and stack, running every command once to prove it works. Run once per project, and again when the stack changes.
argument-hint: "[extra instructions]"
disable-model-invocation: true
---
Set up the quality tooling and project-specific instructions for this project. Extra instructions: $ARGUMENTS

Goal: the project's own tools check quality (its typechecker, linter, tests, coverage, secrets scanner, dependency audit, architecture rules), the Commands section of AGENTS.md says exactly how to run them, and CI runs the same thing. Prefer the tools the team already uses. Nothing is guessed: every command is run once before it is written down.

1. Branch
   - If you are on the base branch, `git switch -c chore/setup-quality`.

2. Inspect the project
   - Languages, frameworks and versions (manifests, lock files, toolchain files).
   - Package manager and existing scripts (package.json scripts, Makefile, justfile, tox/nox, Taskfile).
   - Existing linter, formatter, typechecker and test runner, and their configs.
   - Source and test layout; the architecture's layers if they are visible in the folder structure; generated code.
   - The base branch (what origin/HEAD points to) and existing CI workflows.
   - Report what you found in a short table before changing anything.

3. Propose the setup
   Prefer the project's existing tools; add a new tool only where nothing covers the check, and list every new dev dependency.
   - Checks: one command for typecheck, lint and tests that is fast enough to run after every change (changed files only if the runner supports it).
   - Full checks: everything CI should block on: all tests with coverage (changed lines covered, against the base branch), a secrets scan, a dependency audit, duplication and architecture checks.
   - Format, Install, Run app, Run one test file, Deploy.
   - Linter rules that enforce the anti-slop standard: no debug output, no TODO comments, no skipped or focused tests, no blanket suppressions, limits on complexity, function length, parameters and nesting, no typing escape hatches.
   - Architecture rules for the layers you found.
   - Mutation testing, if the ecosystem has a standard tool, for CI's weekly run.
   The files in examples/ show starting points for common stacks (ESLint, Ruff, golangci-lint, dependency-cruiser, import-linter) and examples/stacks.md lists typical commands. Adapt them; don't copy blindly. For other languages, use that ecosystem's standard tools for the same checks.

   Show the proposal as one table: command or rule → tool → new dependency? Then ask for approval with AskUserQuestion (apply all / apply without new dependencies / let me change some), or end with `NEEDS_INPUT:` and wait where that tool isn't available.

4. Apply (after approval)
   - Install the approved dev dependencies with the package manager.
   - Add the linter rules to the existing linter config, and the architecture config.
   - Run every command once. If the existing code fails a new rule, don't fix the code in this change: either set the rule to warn for now, or scope it to new code, and list the baseline violations for me as follow-up work.
   - Fill the Commands section of AGENTS.md (I approve the edit).
   - Draft the rest of AGENTS.md from what you found: Project line, Architecture (layers, where new code goes, import rules), Conventions (error helper, logger, data types, patterns not to copy) and Gotchas. Mark anything you inferred rather than read with "(inferred, please confirm)" and list those for me. Leave a <FILL: ...> line where you could not find the answer.
   - Adapt .claude/rules/: change each file's `paths:` globs to this project's real folders, delete rule files for areas the project doesn't have (for example frontend.md in a backend-only service), and replace generic lines with the project's actual libraries (for example the real validation or ORM library).
   - Fill .github/workflows/quality.yml: the toolchain and dependency install steps for this stack, the Full checks command, and the mutation command for the weekly job (or delete that job).

5. Verify and report
   - Run the Checks and Full checks commands and show the output.
   - Report: what is configured, what is skipped and why, new dependencies, baseline violations to clean up later.
   - Recommend protecting the base branch on GitHub: pull requests required, the "Quality" check green, one approval, no force pushes.
   - Commit the setup as its own change, then /ship it.
