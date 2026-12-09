Status: draft

# <Feature name>

## Problem
<Why this is needed, who has the problem, what happens today, and the business outcome. Link the ticket.>

## Goals and non-goals
- Goal: <what will be true when this ships>
- Non-goal: <what this deliberately does not do>

## Acceptance criteria
Each criterion is observable and becomes at least one automated test.
- AC1: Given <state>, when <action>, then <result>.
- AC2: Given <state>, when <action>, then <result>.

## Current state
<Relevant files, functions, data and patterns that exist today, with paths. Helpers to reuse. Patterns not to copy.>

## Design
- Approach: <the simplest design that meets every criterion>
- Files to change: <path: what changes>
- Files to create: <path: purpose>
- Interfaces and data: <signatures, schemas, API shapes>
- Alternatives considered: <option: why not chosen>
- Decisions to record: <decisions that outlive this feature → docs/adr/NNNN-title.md, or "none">

## Edge cases and failure modes
- <empty, null, boundaries, concurrency, partial failure, retries, timeouts, permissions, large inputs>

## Non-functional requirements
Fill each line, or write "Not applicable: <reason>".
- Security and privacy (S14, S16): <new input, auth checks, personal data, secrets>
- Performance (S17): <budget for hot paths, expected load, queries added>
- Observability (S20): <logs, metrics, alerts; how we will know in production that it works>
- Compatibility (S19): <API, schema or behavior changes; who depends on current behavior>
- Data and migration (S15): <migrations, backfill, existing data>
- Configuration (S22): <new environment variables or settings>
- Dependencies (S23): <new packages and why; license and maintenance checked>
- Accessibility and i18n (S24): <UI changes>
- Documentation (S26): <README, API docs, CHANGELOG, runbook updates>

## Test plan
| Criterion | Test file | Test name | Type |
| --- | --- | --- | --- |
| AC1 | <path> | <name> | unit / integration / e2e / contract / property |

## Delivery
- Pull requests: <one PR, or the sequence of small PRs (about 400 changed lines or fewer each) and what each delivers>
- Spike needed first: <what is uncertain, or "no">

## Risks
- <risk> → <mitigation>

## Rollout and rollback
- Rollout: <feature flag, migration order, gradual rollout>
- Verification after release: <health checks, metrics, logs to watch, for how long>
- Rollback: <exact steps to undo>

## Tasks
Small, ordered steps. Each ends with a check that passes and a checkpoint commit.
1. <step> → check: <command or test>

## Open questions
- <question for the human, or "none">

## Critic notes
<Filled after the plan-critic review: what changed because of it, and what was rejected and why.>
