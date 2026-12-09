---
name: init
description: Set up (or upgrade) the expert workflow in the current project - install the kit, detect the stack, verify every check command by running it, draft the project-specific parts, and get the user's approval. Use when the user runs /expert-workflow:init or asks to set up the workflow in a project.
argument-hint: "[extra instructions]"
disable-model-invocation: true
---
Set up the expert workflow in this project. Extra instructions: $ARGUMENTS

The installer and the kit ship with this plugin: `${CLAUDE_PLUGIN_ROOT}/install.sh` and `${CLAUDE_PLUGIN_ROOT}/kit/`.

1. Check the starting point
   - Ask questions with AskUserQuestion (recommended option first); fall back to ending with `NEEDS_INPUT:` only where that tool isn't available.
   - Confirm this is a git repository. If not, ask whether to run `git init`.
   - If there are uncommitted changes, list them and ask whether to continue (the setup should be its own change).
   - Create a branch for the setup: `git switch -c chore/expert-workflow` (or reuse it if it exists).
   - If `.claude/hooks/lib.sh` already exists, this is an upgrade: say so, and pass `--upgrade` in the next step. An upgrade replaces only the kit's own files (hooks, scripts, agents, skills) and keeps everything the team changed.

2. Install and detect
   - Ask one question first: show the workflow status line (branch, spec status and the next command to type, at the bottom of Claude Code)? It goes in my personal `.claude/settings.local.json` and never replaces a status line I already have. Recommend yes.
   - Run `bash "${CLAUDE_PLUGIN_ROOT}/install.sh" "$PWD"` (add `--upgrade` for an upgrade, `--statusline` if I said yes). It copies the kit without overwriting the project's files, merges `.claude/settings.json` and `CLAUDE.md`, pre-fills `.claude/quality.conf` from evidence in the project, and runs the guardrail self-test.
   - Show me its summary. If the self-test failed, stop and report why.
   - The new hooks may switch on right away or only after a restart; setup works either way. Edits to `.claude/quality.conf`, `CLAUDE.md` and CI workflows ask for my approval, and whenever you stop to wait for me without AskUserQuestion, end with `NEEDS_INPUT:`.
   - On an upgrade, compare the "How to work here" section of `${CLAUDE_PLUGIN_ROOT}/kit/CLAUDE.md` with the project's CLAUDE.md. The installer keeps the project's copy, so list the kit's lines that are missing and offer to add them (new lines in this version route plain requests through /do, ask questions with AskUserQuestion, and use /review and /critique).

3. Verify and complete the setup
   Follow the setup-quality skill now installed at `.claude/skills/setup-quality/SKILL.md`, steps 2 to 5, with these additions:
   - Every pre-filled command in `.claude/quality.conf` is a guess. Run each one. Fix the ones that fail, and replace guesses that don't match how this team actually works (for example a Makefile target they use instead).
   - For each empty field, propose a value from the project's existing tools, or a new dev dependency, or leave it empty with a reason.
   - Show the full proposal as one table: field → value → verified by running? → new dependency? Also list the CLAUDE.md and `.claude/rules/` changes you will make. Then ask for approval with AskUserQuestion (apply all / apply without new dependencies / let me change some) and wait.

4. Apply after approval
   - Apply everything from setup-quality step 4: dependencies, linter rules, architecture config, quality.conf, CLAUDE.md, rules, CI setup steps.
   - Run `scripts/run-checks.sh` and `scripts/quality-gate.sh` and show the output.
   - When every configured command has run successfully, set `SETUP_VERIFIED="yes"` in `.claude/quality.conf`.
   - Commit the setup as one change: `chore: add expert workflow`.

5. Personal rules (optional)
   - If `~/.claude/CLAUDE.md` doesn't contain the heading "How I want code written", offer to add the personal rules from `${CLAUDE_PLUGIN_ROOT}/kit/user-level/CLAUDE.md` to it. Only do it if I agree; never overwrite what is there.

6. Hand over
   - Summarize: what is enforced now, what is skipped and why, follow-up work (rules that existing code violates).
   - Tell me to restart Claude Code so every hook is surely loaded, then try one item from "Test the setup" in the kit's README.
   - Tell me about the other Claude Code features the kit uses: `/review` and `/critique` (subagent reviews that wait for the result), `/deep-review` (a multi-reviewer workflow for large or risky pull requests), background sessions (`/do … in the background`, watched with `claude agents`), and `/goal` for letting an approved spec run to completion in this session.
   - Tell me the one command to remember from now on: `/do <what I want>` picks the right workflow, and `/do` alone shows where things stand and what to type next.
   - Suggest opening a PR for the setup branch so the team reviews it, and protecting the main branch (PR required, the "Quality gate" check green, one approval, no force push).
