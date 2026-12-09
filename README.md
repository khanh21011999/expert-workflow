# Expert Workflow for Claude Code

A Claude Code plugin that makes Claude work like a senior engineer and stops AI slop:

- **Plan before code**: no code until you approve a spec, enforced by a hook.
- **Guardrails it can't switch off**: protected branches, secrets, lock files and its own checks are blocked.
- **Your team's tools as gates**: typecheck, lint, tests, architecture, duplication, secrets, audit and coverage, detected and set up for each project.
- **Independent review**: a read-only reviewer with a 32-section engineering standard, on the whole pull request.
- **Human-sized changes**: branches, small checkpoint commits, PRs under a size limit, docs kept current.

## Install (once per machine)

In Claude Code:

```
/plugin marketplace add khanh21011999/expert-workflow
/plugin install expert-workflow@anti-slop
```

Or from a terminal: `claude plugin marketplace add khanh21011999/expert-workflow && claude plugin install expert-workflow@anti-slop`.

Requirements: git 2.22+, bash, perl and jq (the guardrails fail closed without jq). macOS, Linux or WSL.

## Set up a project (once per project)

Open Claude Code in the project and run:

```
/expert-workflow:init
```

Claude:

1. Creates a `chore/expert-workflow` branch.
2. Installs the kit into the project without overwriting your files. Your `.claude/settings.json` and `CLAUDE.md` are merged.
3. Detects your stack (Node with npm, pnpm, yarn or bun; Python with uv, poetry or pip; Go; Rust; Gradle; Maven) and pre-fills `.claude/quality.conf`.
4. Runs the guardrail self-test (76 attack cases).
5. Verifies every detected command by running it, proposes the rest, drafts the project parts of `CLAUDE.md`, adapts the rule files and the CI setup, and waits for your approval.
6. Applies it, runs the checks, and commits it as one change.

Then restart Claude Code, open a PR for the setup branch, and protect your main branch on GitHub: PR required, the "Quality gate" check green, one approval, no force push. Run `/sandbox` once.

**Upgrading:** run `claude plugin update expert-workflow@anti-slop`, then `/expert-workflow:init` in each project. It detects the existing setup and replaces only the kit's own files (hooks, scripts, agents, skills). Your settings, rules and `CLAUDE.md` stay as they are.

**Without the plugin:** clone this repository and run `./install.sh /path/to/project`, then `/setup-quality` in Claude Code.

## Prompts to use

After setup, these are the commands and prompts for each kind of work. Arguments in angle brackets are yours.

| Situation | Type this |
| --- | --- |
| Set up or upgrade a project | `/expert-workflow:init` |
| Re-check tools after changing the stack | `/setup-quality` |
| New feature | `/plan <what and why, who it's for, constraints>` |
| Approve the spec (your terminal, not Claude) | `scripts/approve-spec.sh` |
| Build an approved spec, watching | `/feature` |
| Build an approved spec, unattended | `scripts/claude-loop.sh specs/<name>.md` (terminal) |
| Not sure an approach works | `/spike <the one question to answer>` |
| Bug | `/bugfix <symptom, how to reproduce, logs>` |
| Clean up code | `/refactor <what gets simpler and why>` |
| Ready for review | `/ship` |
| Reviewers commented | `/address-review` |
| Merged, deploy it | `/release` |
| Claude made a mistake you corrected | `/learn <what went wrong>` |

Plan sessions deserve the most effort: start them with `claude --effort xhigh`.

Example prompts that work well:

```
/plan Let users reset their password by email. The link expires after 30 minutes and works once.
Only for accounts with a verified email. We use the existing mailer in src/lib/mail.

/bugfix Checkout total is wrong when a coupon and a gift card are combined.
Reproduce: cart of 2 items, coupon SAVE10, gift card 5.00. Expected 13.00, got 8.00.

/spike Can our Postgres 15 setup handle a full-text search on 2M product rows under 100 ms?

/refactor Split src/billing/invoice.ts (900 lines) into calculation, formatting and persistence,
with no behavior change.

/learn You added a new date helper instead of using src/lib/dates.ts. Always reuse it.
```

For a quick question or a one-line change, plain prompts are fine. Claude still works on a branch, and the checks still apply.

## What is enforced, and how

| Mechanism | Enforces |
| --- | --- |
| `pre-edit.sh` (before every edit) | Resolves `..`, symlinks and letter case first. No edits on protected branches or detached HEAD; no edits to secrets, lock files, git internals, guardrails, `PROTECTED_PATHS` or files outside the project; no code unless the active spec's exact content was approved; the active-spec pointer can't be moved off an unapproved spec |
| `pre-bash.sh` (before every shell command) | Closes the common shell routes: no approving specs, no shell writes to specs, secrets or guardrails, no commits on protected branches, no force pushes or pushes to protected branches |
| `stop-check.sh` (when Claude tries to finish) | `scripts/run-checks.sh` passes (skipped when nothing changed since the last pass); no slop in added lines; no weakened or deleted tests; no code written during planning or on a protected branch by any route. `NEEDS_INPUT:` lets Claude stop to ask you. Relaxed on `spike/` branches |
| `format-file.sh` (after every edit) | Your formatter |
| `session-start.sh` | Baseline per branch (kept across sessions and loop rounds); reminders for unconfigured setup, protected branch, active spec and progress notes |
| `scripts/quality-gate.sh` | Architecture, duplication, secrets, dependency audit, changed-line coverage (your tools, from quality.conf), plus built-in PR size and docs-with-API-changes checks |
| `settings.json` | Deny rules for secrets, guardrails, force push, `--no-verify`, self-approval; ask rules for push, resets, deletes, deploys, `quality.conf` edits |
| Agents | `plan-critic` and `reviewer`, read-only, with the full standard preloaded; agents and skills can only be changed by you |
| CI | `quality.yml` runs the full gate on every PR and mutation testing weekly; `claude-review.yml` adds an AI PR review |

## How approval works
`scripts/approve-spec.sh` records a hash of the spec's exact content. The hooks treat a spec as approved only while its content still matches a recorded hash, so editing the spec (by anyone) makes it a draft again, and writing "approved" into it grants nothing. It also refuses specs with unfilled `<...>` placeholders unless you add `--force`.

## What init installs in your project

Init also offers to add personal rules (`kit/user-level/CLAUDE.md`) to your `~/.claude/CLAUDE.md`, for every project on your machine.

| Path | Purpose |
| --- | --- |
| `CLAUDE.md` | Project facts and how to work (drafted by init, merged into yours if you have one) |
| `.claude/quality.conf` | The one file to tune: commands and limits for this project |
| `.claude/settings.json` | Permissions and hooks |
| `.claude/hooks/` | `session-start.sh`, `pre-edit.sh`, `pre-bash.sh`, `format-file.sh`, `stop-check.sh`, and `lib.sh` (shared path, spec and branch rules, so every guard agrees) |
| `.claude/rules/` | API, frontend, database, testing, security rules loaded per path |
| `.claude/agents/` | `plan-critic`, `reviewer` |
| `.claude/skills/` | `engineering-standards` (S1–S32), `setup-quality` (with per-stack examples), `plan`, `spike`, `feature`, `bugfix`, `refactor`, `ship`, `address-review`, `release`, `learn` |
| `specs/TEMPLATE.md` | Spec template including non-functional requirements, delivery plan and rollback |
| `docs/adr/TEMPLATE.md` | Decision record template |
| `scripts/` | `approve-spec.sh` (human only, run in your own terminal; records the spec's content hash), `run-checks.sh`, `quality-gate.sh`, `pr-diff.sh` (the whole PR, what every review sees), `claude-loop.sh`, `selftest.sh` |
| `.github/workflows/` | `quality.yml`, `claude.yml`, `claude-review.yml` |

## Develop this plugin

- `kit/` holds everything `init` installs into a project; `install.sh` is the installer; `skills/init/` is the `/expert-workflow:init` command.
- Run `kit/scripts/selftest.sh` after any change. CI runs it on Linux and macOS, with shellcheck.
- Check the plugin with `claude plugin validate --strict .` before a release, and bump `version` in `.claude-plugin/plugin.json` so users receive it.

## Known limits
- The shell guard is pattern-based: it stops the common routes around the guardrails, not a determined workaround. The Stop hook's backstops, the sandbox, CI and human review cover the rest.
- Hooks need `jq`; they fail closed without it.
- The weakened-test check counts assertion lines, so merging several assertions into one is flagged; Claude then explains with `NEEDS_INPUT:` and you decide.
- The slop scan is a pattern backstop; your linter rules are the primary check, and judgment (over-engineering, design) is the reviewers' job.
- AI review is not a guarantee. Keep human review for auth, payments, data migrations and infrastructure.
