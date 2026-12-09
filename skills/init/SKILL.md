---
name: init
description: Set up (or upgrade) the expert workflow in the current project - copy the kit, set up the project's real quality tools by running every command once, draft the project-specific parts of AGENTS.md, and get the user's approval. Use when the user runs /expert-workflow:init or asks to set up the workflow in a project.
argument-hint: "[extra instructions]"
disable-model-invocation: true
---
Set up the expert workflow in this project. Extra instructions: $ARGUMENTS

The installer and the kit ship with this plugin: `${CLAUDE_PLUGIN_ROOT}/install.sh` and `${CLAUDE_PLUGIN_ROOT}/kit/`. Ask questions with AskUserQuestion (recommended option first); where that tool isn't available, ask in plain words.

1. Check the starting point
   - Confirm this is a git repository. If not, ask whether to run `git init`.
   - If there are uncommitted changes, list them and ask whether to continue (the setup should be its own change).
   - Create a branch for the setup: `git switch -c chore/expert-workflow` (or reuse it if it exists).
   - If `.claude/kit-manifest.txt` or `.claude/hooks/` already exists, this is an upgrade: say so, and pass `--upgrade` in the next step. An upgrade replaces only the kit's own files (skills, agents, its two scripts), removes kit files this version no longer has (the old guard scripts, and the old /plan, /review, /ship and /deep-review, whose names Claude Code now uses itself), and keeps everything the team changed.

2. Install
   - Ask three questions in one call:
     - Show the workflow status line (branch, spec status, files changed this session and the next command, at the bottom of Claude Code)? Recommend yes.
     - Turn on Claude Code's sandbox, so shell commands can't write outside the project or into Claude Code's own settings? Recommend yes on macOS, Linux and WSL2; it isn't available on native Windows.
     - Add Claude to GitHub: a Claude review on every pull request and `@claude` in comments? Say it needs the `ANTHROPIC_API_KEY` repository secret (or the Claude GitHub app, via `/install-github-app`), costs API usage per PR, and overlaps with `/spec-review` and the built-in `/ship` review. Recommend no unless the team wants reviews from CI.
     The first two go in my personal `.claude/settings.local.json`, which isn't committed.
   - Run `bash "${CLAUDE_PLUGIN_ROOT}/install.sh" "$PWD"` with `--upgrade`, `--statusline`, `--sandbox` and `--claude-ci` as chosen. It copies the kit without overwriting the project's files, merges `.claude/settings.json`, and puts the project instructions in `AGENTS.md` (read by Claude Code and other coding agents): it adds the kit's working rules to an existing `AGENTS.md`, renames a `CLAUDE.md` that an earlier kit version made, and adds an `@AGENTS.md` import to a `CLAUDE.md` of the team's own, because Claude Code reads `AGENTS.md` by itself only when there is no `CLAUDE.md`. Show me its summary.
   - On an upgrade:
     - If `.claude/quality.conf` exists, move its commands into the Commands section of AGENTS.md (Checks, Full checks, Format, Base branch), then delete it.
     - The installer keeps the project's "How to work here" section, so compare it with `${CLAUDE_PLUGIN_ROOT}/kit/AGENTS.md`, list the kit's lines that are missing and the lines that mention the old scripts (approve-spec, quality-gate, run-checks, hooks that block), and offer to update them.
   - If the project has a `CLAUDE.md` of its own with project facts, offer to move them into `AGENTS.md` and delete `CLAUDE.md`, so every agent reads the one file (Claude Code then reads `AGENTS.md` by itself).
   - Edits to `AGENTS.md`, `CLAUDE.md` and CI workflows ask for my approval.

3. Set up the quality tools
   Follow the setup-quality skill now installed at `.claude/skills/setup-quality/SKILL.md`, steps 2 to 5. Every command it writes into AGENTS.md must have been run once in this repository.

4. Commit
   - Commit the setup as one change: `chore: add expert workflow`.

5. Personal rules (optional)
   - If `~/.claude/CLAUDE.md` doesn't contain the heading "How I want code written", offer to add the personal rules from `${CLAUDE_PLUGIN_ROOT}/kit/user-level/CLAUDE.md` to it. Only do it if I agree; never overwrite what is there.

6. Hand over
   - Summarize what is set up, what is skipped and why, and follow-up work (rules that existing code violates).
   - Tell me to restart Claude Code so the session tracker and the finish check load.
   - Tell me the one command to remember from now on: `/do <what I want>` picks the right workflow, and `/do` alone shows where things stand and what to type next Every request gets a workflow with its own pipeline: questions, audits, investigations and decisions are read-only (`/explain`, `/audit`, `/investigate`, `/decide`); changes go through `/spec`, `/bugfix`, `/hotfix`, `/refactor`, `/optimize`, `/migrate`, `/test`, `/chore`, `/spike` or `/breakdown`.
   - Mention the other features: `/spec` (plan mode, then the spec), `/spec-review` and `/critique` (subagent reviews against the spec and standard that wait for the result), Claude Code's built-in `/ship`, `/code-review max` or `ultra` for large or risky pull requests, `/simplify` and `/security-review`, background sessions (`/do … in the background`, watched with `claude agents`), and `/goal` for letting an approved spec run to completion.
   - Suggest opening a PR for the setup branch so the team reviews it, and protecting the base branch on GitHub (pull requests required, the "Quality" check green, one approval, no force pushes): that, not a script, is what keeps unreviewed code out of it.
