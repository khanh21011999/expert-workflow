---
name: setup-quality
description: Inspect this project and fill .claude/quality.conf, the linter's anti-slop rules, the architecture rules, the CI setup and the CLAUDE.md commands for its language and tools. Run once per project, and again when the stack changes.
argument-hint: "[extra instructions]"
disable-model-invocation: true
---
Set up the quality tooling and project-specific instructions for this project. Extra instructions: $ARGUMENTS

Goal: every field in .claude/quality.conf holds a command that really works in this repository, using the tools the team already uses where possible. Nothing is guessed: every command is run once before it is written down. Values pre-filled by install.sh are guesses from project files; verify each one by running it.

1. Branch
   - If you are on a protected branch, `git switch -c chore/setup-quality`.

2. Inspect the project
   - Languages, frameworks and versions (manifests, lock files, toolchain files).
   - Package manager, existing scripts (package.json scripts, Makefile, justfile, tox/nox, Taskfile).
   - Existing linter, formatter, typechecker and test runner, and their configs.
   - Source and test layout; the architecture's layers if they are visible in the folder structure.
   - Existing CI workflows.
   - Report what you found in a short table before changing anything.

3. Propose the configuration
   For each field in .claude/quality.conf, propose a value. Prefer the project's existing tools; add a new tool only where nothing covers the check, and list every new dev dependency.
   - STACK, SOURCE_PATHS, TEST_GLOBS.
   - CHECK_COMMANDS: fast typecheck, lint and tests (changed files only if the runner supports it). FULL_CHECK_COMMANDS: all tests with a coverage report.
   - FORMAT_COMMAND for a single file ({file}).
   - ARCHITECTURE_COMMAND, DUPLICATION_COMMAND, SECRETS_COMMAND ({files} for changed files), AUDIT_COMMAND, COVERAGE_COMMAND (changed lines against BASE_BRANCH), MUTATION_COMMAND.
   - BASE_BRANCH, PROTECTED_BRANCHES, PUBLIC_API_GLOBS, DOCS_GLOBS, PROTECTED_PATHS (generated code, applied migrations).
   - REQUIRED_CHECKS: every check this project can support. Remove one only with a stated reason (for example, docs when there is no public API).
   - Linter rules that enforce the anti-slop standard (no debug output, no TODO comments, no skipped or focused tests, no blanket suppressions, complexity, function length, parameter count, nesting, typing escape hatches).
   - Architecture rules for the layers you found.
   The files in examples/ show starting points for common stacks (ESLint, Ruff, golangci-lint, dependency-cruiser, import-linter) and examples/stacks.md lists typical commands. Adapt them; don't copy blindly. For other languages, use that ecosystem's standard tools for the same checks.

   Show the proposal as a table: field → value → tool → new dependency? Then ask for approval with AskUserQuestion (apply all / apply without new dependencies / let me change some), or end with `NEEDS_INPUT:` and wait where that tool isn't available.

4. Apply (after approval)
   - Install the approved dev dependencies with the package manager.
   - Add the linter rules to the existing linter config, and the architecture config.
   - Run every command once. If the existing code fails a new rule, don't fix the code in this change: either set the rule to warn for now, or scope it to new code, and list the baseline violations for me as follow-up work.
   - Fill .claude/quality.conf (I approve each edit).
   - Fill the Commands section of CLAUDE.md with the same commands.
   - Draft the rest of CLAUDE.md from what you found: Project line, Architecture (layers, where new code goes, import rules), Conventions (error helper, logger, data types, patterns not to copy) and Gotchas. Mark anything you inferred rather than read with "(inferred, please confirm)" and list those for me. Leave a <FILL: ...> line where you could not find the answer.
   - Adapt .claude/rules/: change each file's `paths:` globs to this project's real folders, delete rule files for areas the project doesn't have (for example frontend.md in a backend-only service), and replace generic lines with the project's actual libraries (for example the real validation or ORM library).
   - Add `specs/*.progress.md` to the root .gitignore (progress notes are working notes, not part of the PR).
   - Fill the setup steps in .github/workflows/quality.yml for this stack (toolchain, dependency install, tool install) so CI runs scripts/quality-gate.sh --full.

5. Verify and report
   - Run `scripts/run-checks.sh` and `scripts/quality-gate.sh` and show the output.
   - When every configured command has run successfully, set `SETUP_VERIFIED="yes"` in .claude/quality.conf.
   - Report: what is configured, what is skipped and why, new dependencies, baseline violations to clean up later.
   - Commit the setup as its own change, then /ship it.
