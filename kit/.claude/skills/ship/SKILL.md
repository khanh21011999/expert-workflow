---
name: ship
description: Final checks, clean commits and a small, well-described pull request.
disable-model-invocation: true
---
Ship the current work. Extra instructions: $ARGUMENTS

1. Check the state
   - Run git status, git log against the base branch, and the full diff. If the work is unfinished, stop and say so.
   - You must be on a feature branch, never a protected branch.
   - Confirm no secrets, .env files, build output, .claude/.state, progress notes or unrelated files are included.

2. Final checks
   - Typecheck, lint, the full test suite, then `scripts/quality-gate.sh --full`. If anything fails, stop and report it.
   - PR size: if the change exceeds the limit in .claude/quality.conf, stop and propose how to split it into smaller PRs (S25.4).
   - Docs: README, API docs, CHANGELOG and decision records updated where behavior changed (S26). Move proposed decision records to "accepted" only if I approved the spec that proposed them.

3. Commits
   - Commit any remaining work as small logical commits. Refactors separate from behavior changes. Include the approved spec in the first commit if not committed yet; never commit specs/*.progress.md.
   - Messages: imperative summary under 72 characters, then why.

4. Pull request
   - Push the branch (I will confirm) and open a PR with `gh pr create`.
   - Description: link to the spec, what changed and why, acceptance criteria and their tests, how it was verified (commands and results), observability and rollback notes, risks, and what the reviewer should look at closely.
   - Never force-push and never merge. A human reviews and merges. Use /address-review for review comments.

5. Report the PR link. If the spec plans more PRs, say which comes next.
