---
name: address-review
description: Respond to every review comment on the current pull request - fix it or explain why not - then push.
argument-hint: "[extra instructions]"
disable-model-invocation: true
---
Address the review on the current pull request. Extra instructions: $ARGUMENTS

1. Collect the feedback
   - Find the PR for this branch: `gh pr view --json number,url,reviewDecision`.
   - Read every review and comment: `gh pr view --comments` and `gh api repos/{owner}/{repo}/pulls/<number>/comments` for inline comments.
   - Read CI results: `gh pr checks`. Failing checks are feedback too.

2. Triage each comment
   - Make a table: comment → agree / disagree / question → planned action.
   - Agree: fix it. Disagree: prepare a short, respectful reason with evidence. Question: answer it. Unclear: ask the reviewer rather than guessing.
   - If a comment asks for a change outside the approved spec, stop and ask me with AskUserQuestion (decline with an explanation / follow up in a new spec / change the spec), or `NEEDS_INPUT:` where that tool isn't available.

3. Fix
   - One commit per logical fix, message referencing the comment.
   - Run typecheck, lint, tests and `scripts/quality-gate.sh`. Use the reviewer subagent on the new full diff if the fixes are more than trivial.

4. Reply and push
   - Show me the planned replies and ask with AskUserQuestion whether to send them as written, then push (I will confirm) and reply to each comment with what changed or why not: `gh pr comment` or the review-comment reply API.
   - Never resolve a reviewer's thread yourself, never force-push, never merge.

5. Report: comments addressed, replies sent, checks status.
