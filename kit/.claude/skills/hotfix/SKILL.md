---
name: hotfix
description: Handle a production incident - stop the damage first (roll back or turn off), then the smallest fix from what is deployed, fast review, release with the user's go-ahead, and a blameless postmortem.
argument-hint: "<what is broken in production, since when, who is affected>"
disable-model-invocation: true
---
Hotfix: $ARGUMENTS

Speed matters, and so does not making it worse. Every action on production waits for my go-ahead.

1. Assess (minutes, not hours)
   - Restate the impact: what is broken, who is affected, since when. Find what changed recently: the last deploys and merges (`git log` on the deployed branch or tag), config changes, dependency bumps.

2. Stop the damage first
   - If a recent change is the likely cause, propose rolling it back, or turning it off with a feature flag, before any fix. Show the exact command and ask with AskUserQuestion: roll back now / turn off the flag / go straight to a fix. Run nothing on production without my choice.

3. Smallest fix
   - Branch from what is deployed (the release tag or production branch, not the base branch if they differ): `git switch -c hotfix/<short-name> <deployed-ref>`.
   - Reproduce with a failing test if at all possible, make the smallest fix, no cleanup. Run the Checks command from AGENTS.md.

4. Fast review
   - Run /spec-review with "hotfix: <impact>" as its focus; fix blockers only, note the rest for later.

5. Release
   - Ship it (`/do ship it`), then deploy only after I say so (`/release`), and verify the symptom is gone in production.
   - Make sure the fix also reaches the base branch (merge or cherry-pick) so the next release doesn't bring the bug back.

6. Postmortem
   - Write docs/postmortems/<YYYY-MM-DD>-<short-name>.md, blameless: timeline, impact, root cause, what went well, what didn't, and actions with owners. Turn each preventable cause into a rule with /learn or a test.
