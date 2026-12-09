---
name: ship
description: Final checks, clean commits and a small, well-described pull request.
argument-hint: "[extra instructions]"
disable-model-invocation: true
---
Ship the current work. Extra instructions: $ARGUMENTS

1. Check the state
   - Run git status, git log against the base branch, and the full diff. If the work is unfinished, stop and say so.
   - You must be on a feature branch, never the base branch.
   - Confirm no secrets, .env files, build output, .claude/.state, progress notes or unrelated files are included.

2. Final checks
   - Run the Full checks command from CLAUDE.md. If anything fails, stop and report it.
   - If no /review has run since the last code change, run the /review skill now and fix blockers and majors first.
   - PR size: `.claude/hooks/track-changes.sh size` prints the changed lines (lock files not counted). Over the limit in CLAUDE.md: stop and propose how to split it into smaller PRs (S25.4).
   - Docs: README, API docs, CHANGELOG and decision records updated where behavior changed (S26). Move proposed decision records to "accepted" only if I approved the spec that proposed them.

3. Commits
   - Commit any remaining work as small logical commits. Refactors separate from behavior changes. Include the approved spec in the first commit if not committed yet; never commit specs/*.progress.md.
   - Messages: imperative summary under 72 characters, then why.

4. Pull request
   - Show me the PR title, the commits and the diff size, and ask with AskUserQuestion: open the PR / open it as a draft / not yet. Then push the branch (the push asks for my confirmation too) and open the PR with `gh pr create` (add `--draft` if I chose that).
   - Description: link to the spec, what changed and why, acceptance criteria and their tests, how it was verified (commands and results), observability and rollback notes, risks, and what the reviewer should look at closely.
   - Never force-push and never merge. A human reviews and merges. Use /address-review for review comments.

5. Report the PR link. If the spec plans more PRs, say which comes next.
