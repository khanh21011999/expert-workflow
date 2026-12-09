---
name: release
description: Own a merged change through deploy - pre-release checks, deploy with approval, verify in production, roll back if needed.
argument-hint: "[version or what to release]"
disable-model-invocation: true
---
Release: $ARGUMENTS

You own the change until it is verified in production. Every deploy or rollback command needs my explicit confirmation.

1. Before release
   - Read the spec's "Rollout and rollback" section and AGENTS.md's deploy instructions. If either is missing, stop with `NEEDS_INPUT:`.
   - Confirm: the PR is merged, CI is green on the release commit, migrations are ordered and reversible, feature flags are in their starting state, the rollback steps are written down.
   - Write the release note (CHANGELOG entry if not already there).

2. Deploy
   - Show me the exact deploy command and what it will do, and ask with AskUserQuestion (deploy now / not yet). Run it only after I choose deploy; the command's own permission prompt asks again.
   - For gradual rollouts, advance one step at a time with my confirmation.

3. Verify in production
   - Check what the spec says to watch: health checks, error rates, latency, key metrics, logs for new errors, for the stated time.
   - Compare against the pre-release baseline. Report the numbers, not impressions.

4. Decide
   - Healthy: report the evidence. The spec stays as approved; the merged PR and release note are the record.
   - Unhealthy: recommend rollback with the evidence, and ask with AskUserQuestion (roll back now / keep watching / I'll handle it). Run the written rollback only after I choose it. Then verify the rollback the same way.

5. Follow up
   - If anything went wrong, draft a blameless postmortem in docs/postmortems/<date>-<name>.md: timeline, impact, root cause, what went well, action items. Propose /learn entries for new rules.
