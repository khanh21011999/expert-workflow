# Expert Workflow for Claude Code

[![Kit CI](https://github.com/khanh21011999/expert-workflow/actions/workflows/ci.yml/badge.svg)](https://github.com/khanh21011999/expert-workflow/actions/workflows/ci.yml)

A Claude Code plugin that makes Claude work the way a senior engineer works, and stops AI slop before it reaches your main branch.

Once a project is set up, Claude:

- **plans before it codes.** A hook blocks code edits until you approve a written spec.
- **works on a branch in small, committed, tested steps.** Edits on `main` are blocked.
- **can't skip your team's checks.** Your typecheck, linter and tests must pass before Claude can say it's done.
- **is caught when it writes slop.** Placeholders, debug leftovers, skipped or weakened tests, and suppressed checks are flagged by your linter and a backstop scan.
- **gets reviewed by someone who didn't write the code.** A read-only reviewer checks the whole pull request against a 32-section engineering standard.
- **can't switch off its own guardrails.** Hooks, agents, skills, settings and the spec approval are out of its reach.
- **ships small, documented PRs.** Changes are size-limited, docs move with API changes, and it owns the change through release.

> Rules alone don't work: a model follows a written rule most of the time, not every time. This plugin combines **guidelines** Claude reads, **hooks** it can't skip, **checks** that must pass, and **independent review**. Judgment calls such as approving the plan and merging stay with you.

---

## Contents

1. [Quick start](#quick-start)
2. [The anti-slop flow](#the-anti-slop-flow)
3. [The workflow, step by step](#the-workflow-step-by-step)
4. [Prompts to use](#prompts-to-use)
5. [How enforcement works](#how-enforcement-works)
6. [The planning gate and spec approval](#the-planning-gate-and-spec-approval)
7. [What counts as slop](#what-counts-as-slop)
8. [The engineering standard (S1–S32) and rule coverage](#the-engineering-standard-s1s32-and-rule-coverage)
9. [Configuration: `.claude/quality.conf`](#configuration-claudequalityconf)
10. [Commands, agents, hooks and scripts](#commands-agents-hooks-and-scripts)
11. [Claude Code features the kit uses](#claude-code-features-the-kit-uses)
12. [Background sessions and parallel work](#background-sessions-and-parallel-work)
13. [The unattended inner loop](#the-unattended-inner-loop)
14. [CI and branch protection](#ci-and-branch-protection)
15. [What init installs](#what-init-installs)
16. [Upgrading](#upgrading)
17. [Troubleshooting](#troubleshooting)
18. [Known limits](#known-limits)
19. [Developing this plugin](#developing-this-plugin)

---

## Quick start

### 1. Install the plugin (once per machine)

In Claude Code:

```
/plugin marketplace add khanh21011999/expert-workflow
/plugin install expert-workflow@anti-slop
```

Or from a terminal:

```bash
claude plugin marketplace add khanh21011999/expert-workflow
claude plugin install expert-workflow@anti-slop
```

This repository is private, so Claude Code downloads it with your own git login. If adding the marketplace fails on authentication, run `export CLAUDE_CODE_PLUGIN_PREFER_HTTPS=1` and try again.

**Requirements:** git 2.22 or later, bash, perl and `jq`, on macOS, Linux or WSL. `jq` is required: without it the guardrails fail closed and block every edit.

### 2. Set up a project (once per project)

Open Claude Code in your project and run:

```
/expert-workflow:init
```

Claude then works through these steps, asking for your approval before anything is final:

1. **Branch.** Creates `chore/expert-workflow`, so the setup is its own reviewable change.
2. **Install.** Copies the kit into the project without overwriting your files. Your `.claude/settings.json` and `CLAUDE.md` are merged, not replaced.
3. **Detect.** Reads your project files and pre-fills `.claude/quality.conf`: package scripts, linters, test runners, formatters, audit tools, API files, generated folders and the base branch. It covers Node (npm, pnpm, yarn, bun), Python (uv, poetry, pip), Go, Rust, Gradle and Maven, and fills a setting only when it finds evidence.
4. **Self-test.** Runs 91 attack cases against the guardrails, including known bypass tricks. All must pass.
5. **Verify.** Runs every detected command to prove it works, fixes wrong guesses and proposes the empty fields. It also drafts the project parts of `CLAUDE.md` and adapts the rule files and CI to your folders and libraries. Then it stops and shows you a table for approval.
6. **Apply.** Installs approved dev dependencies, adds the anti-slop linter rules, runs the checks, marks the setup verified and commits it as one change.
7. **Personal rules** (optional). Offers to add the kit's personal rules to your `~/.claude/CLAUDE.md`.

Then:

- Restart Claude Code so every hook is loaded.
- Open a PR for `chore/expert-workflow`.
- Protect `main` on GitHub (see [CI and branch protection](#ci-and-branch-protection)).
- Run `/sandbox` once, for OS-level limits on what shell commands can reach.

### 3. Work: the one command to remember

```
/do <what you want, in plain words>
```

`/do` picks the right workflow (plan, feature, bugfix, refactor, spike, ship, review, release or learn), says which one it chose and why, and follows it. Type `/do` on its own any time to see where things stand and exactly what to type next. A plain request without any command is routed the same way.

A feature, start to finish:

```
/do Let users reset their password by email. The link expires after 30 minutes and works once.
```

Claude writes the spec. Read it, then approve it **in your own terminal** (Claude can't):

```bash
scripts/approve-spec.sh
```

Then `/do build it`, and `/do ship it`. A bug is just `/do <the symptom>`.

The other commands below still work if you want to pick the workflow yourself. Each one shows a hint of what to type after it in the `/` menu, and if you said yes during init, the status line at the bottom of Claude Code always shows your branch, the spec's status and the next thing to type.

---

## The anti-slop flow

Every feature passes **two human gates**: you approve the plan before any code exists, and you approve the merge. Between them, an inner loop repeats until the checks pass and a reviewer who didn't write the code finds nothing serious.

```mermaid
flowchart LR
    A["1 · Explore<br/>read only, no edits"] --> B["2 · Plan<br/>/plan writes specs/name.md"]
    B --> C["3 · Critique<br/>plan-critic agent attacks the spec"]
    C --> D{"4 · YOU approve<br/>scripts/approve-spec.sh"}
    D -- "changes requested" --> B
    D -- "approved" --> E

    subgraph LOOP ["Inner loop: /feature (watching) or scripts/claude-loop.sh (unattended)"]
        E["5 · Implement<br/>tests first · checkpoint commits"] --> F{"6 · Verify<br/>Stop hook + quality gate"}
        F -- "checks fail" --> E
        F -- "pass" --> G{"7 · Review<br/>fresh reviewer · whole PR"}
        G -- "blocker or major<br/>(max 3 rounds)" --> E
    end

    G -- "clean" --> H["8 · Ship<br/>/ship opens a small PR"]
    H --> I["/address-review<br/>answers every comment"]
    I --> J{"YOU merge<br/>CI green + approval"}
    J --> K["/release<br/>deploy · verify in production"]
    K --> L["9 · Learn<br/>/learn turns a mistake into a rule"]
    L -.-> A
```

Underneath that flow, every action Claude takes passes through gates it can't switch off:

```mermaid
flowchart TD
    S(["Claude takes an action"]) --> K{"Which action?"}

    K -- "edits a file" --> PE["pre-edit.sh<br/>resolves .., symlinks, letter case first"]
    PE --> PE1{"Protected file?<br/>secrets · lock files · .git · guardrails<br/>agents · skills · PROTECTED_PATHS · outside project"}
    PE1 -- yes --> BLK1["Blocked, with the reason"]
    PE1 -- no --> PE2{"On main/master/develop<br/>or detached HEAD?"}
    PE2 -- yes --> BLK2["Blocked: create a branch"]
    PE2 -- no --> PE3{"Active spec not approved<br/>(content hash doesn't match)?"}
    PE3 -- "yes, and the file is code" --> BLK3["Blocked: plan first"]
    PE3 -- no --> OK1["Edit allowed"] --> FMT["format-file.sh runs your formatter"]

    K -- "runs a shell command" --> PB["pre-bash.sh"]
    PB --> PB1{"Approves a spec · writes into specs, secrets or guardrails<br/>commits on a protected branch · force-pushes · pushes to main?"}
    PB1 -- yes --> BLK4["Blocked, with the reason"]
    PB1 -- no --> OK2["Command runs"]

    K -- "tries to finish its turn" --> SC["stop-check.sh"]
    SC --> SC0{"Message has a line starting<br/>NEEDS_INPUT: ?"}
    SC0 -- yes --> ASK["Stops to ask you"]
    SC0 -- no --> SC1{"Code changed during planning<br/>or on a protected branch,<br/>by any route?"}
    SC1 -- yes --> BLK5["Not done: undo or move to a branch"]
    SC1 -- no --> SC2{"Checks configured?"}
    SC2 -- no --> BLK6["Not done: run /setup-quality"]
    SC2 -- yes --> SC3{"Slop in added lines?<br/>Tests weakened or deleted?<br/>run-checks.sh failing?"}
    SC3 -- yes --> BLK7["Not done: findings sent back to Claude,<br/>which keeps fixing"]
    SC3 -- no --> DONE["Turn ends"]

    K -- "opens a pull request" --> PR["CI: quality-gate.sh --full<br/>+ AI PR review"]
    PR --> HUM{"Human approval<br/>+ branch protection"}
    HUM --> MERGE["Merge"]
```

---

## The workflow, step by step

| Step | What happens | Command | Enforced by |
| --- | --- | --- | --- |
| **1. Explore** | Claude reads the code before writing anything. Give it what it can't see: tickets, logs, screenshots, constraints. | plain prompt | `CLAUDE.md` |
| **2. Plan** | Claude creates a branch and researches the code: callers, existing helpers, installed library versions. It then writes `specs/<name>.md` from the template: acceptance criteria, design, edge cases, non-functional requirements, PR plan, rollback. | `/plan <what and why>` | Planning gate (code edits blocked) |
| **3. Critique** | A read-only plan-critic checks the spec against the code. It looks for what to cut, simpler designs, untestable criteria, broken callers and missing edge cases. Claude applies or rejects each finding, with reasons. | automatic in `/plan` | `plan-critic` agent |
| **4. Approve** | You read the spec and approve it by running a script in your own terminal. Claude can't approve, and any later change to the spec makes it a draft again. | `scripts/approve-spec.sh` | Content-hash approval |
| **5. Implement** | Claude first writes one failing test per acceptance criterion. Then it works through the tasks in order, with a check and a checkpoint commit after each, and keeps progress notes. | `/feature` or `scripts/claude-loop.sh` | Pre-edit and pre-bash hooks |
| **6. Verify** | Claude can't finish while checks fail, slop is present or tests were weakened. The quality gate adds architecture, duplication, secrets, PR size and docs checks. | automatic | Stop hook, `quality-gate.sh` |
| **7. Review** | A fresh read-only reviewer checks the whole pull request against the spec and the standard. Blockers go back to step 5, for at most 3 rounds. | automatic in `/feature` | `reviewer` agent |
| **8. Ship** | Full checks run, the PR is held to a size limit, and Claude makes clean commits and opens a PR mapping each criterion to its test. Every review comment then gets answered. | `/ship`, `/address-review` | Quality gate, CI, human merge |
| **9. Release and learn** | Claude deploys with your confirmation, verifies in production and rolls back if unhealthy. Each mistake you correct becomes a rule or a hook. | `/release`, `/learn` | You |

**Pick the path by task size:**

| Task | Path |
| --- | --- |
| Typo, config value, one-line fix | Branch + plain prompt |
| Not sure an approach works | `/spike <question>`, then `/plan` |
| Bug fix | `/bugfix <symptom>` |
| Refactor | `/refactor <goal>` |
| Feature, schema or API change, anything touching several modules | `/plan` → approve → `/feature` → `/ship` → `/address-review` → `/release` |

**Planning deserves the most effort.** As a rule of thumb (not a measured figure), spend about 40% of a feature on the plan and spec, 30% on implementing and 30% on review. Start planning sessions with `claude --effort xhigh`.

A spec is ready to approve when:
- every acceptance criterion is observable (Given/When/Then) and mapped to a named test;
- the design names exact files, interfaces and data changes, and why it's the simplest option;
- non-goals and edge cases are listed;
- risks have mitigations, and rollback is described;
- the tasks are small, each with a check;
- the critic's findings are answered.

---

## Prompts to use

You only need one of these: `/do <anything>` chooses among the rest for you, and `/do` alone tells you the next step. Use the specific command when you want to choose yourself.

| Situation | Type this |
| --- | --- |
| Anything, or "what now?" | `/do <what you want>` or just `/do` |
| Set up or upgrade a project | `/expert-workflow:init` |
| Re-check tools after changing the stack | `/setup-quality` |
| New feature | `/plan <what and why, who it's for, constraints>` |
| Approve the spec (your terminal, not Claude) | `scripts/approve-spec.sh` |
| Build an approved spec, watching | `/feature` |
| Build an approved spec, unattended | `scripts/claude-loop.sh specs/<name>.md` (terminal) |
| Not sure an approach works | `/spike <the one question to answer>` |
| Bug | `/bugfix <symptom, how to reproduce, logs>` |
| Clean up code | `/refactor <what gets simpler and why>` |
| Get an independent review now | `/review` (or `/review security`) |
| Large or risky pull request | `/deep-review` |
| Work in parallel | `/do <request> in the background`, then `claude agents` to watch |
| Let an approved spec run to the end here | `/goal every acceptance criterion in specs/<name>.md has a passing test and scripts/quality-gate.sh passes` |
| Ready for review | `/ship` |
| Reviewers commented | `/address-review` |
| Merged, deploy it | `/release` |
| Claude made a mistake you corrected | `/learn <what went wrong>` |

Examples that work well:

```
/plan Let users reset their password by email. The link expires after 30 minutes and works once.
Only for accounts with a verified email. Use the existing mailer in src/lib/mail.

/bugfix Checkout total is wrong when a coupon and a gift card are combined.
Reproduce: cart of 2 items, coupon SAVE10, gift card 5.00. Expected 13.00, got 8.00.

/spike Can our Postgres 15 setup handle full-text search on 2M product rows under 100 ms?

/refactor Split src/billing/invoice.ts (900 lines) into calculation, formatting and persistence,
with no behavior change.

/learn You added a new date helper instead of using src/lib/dates.ts. Always reuse it.
```

Tips:
- **One task per session.** Run `/clear` between unrelated tasks.
- **Give Claude a way to check itself:** *"Implement step 1. Run the auth tests after and keep going until they pass."*
- **Ask for evidence, not adjectives:** the commands it ran and their output.
- **Stop drift early.** Press `Esc` the moment Claude drifts; `/rewind` (or `Esc` twice) rolls back code and conversation. After two failed corrections, `/clear` and write one better prompt instead of a third correction.
- **When Claude needs you**, it ends its message with a line starting `NEEDS_INPUT:`. That is the only way it can stop with unfinished work.

---

## How enforcement works

The plugin combines four layers. Each rule sits in the strongest layer that can hold it.

| Layer | Purpose | Lives in | Reliability |
| --- | --- | --- | --- |
| **1. Planning gate** | Decide what to build, and how to prove it works, before code exists | `/plan`, `specs/`, `plan-critic`, `approve-spec.sh`, `pre-edit.sh` | Code edits blocked until a human approves the spec |
| **2. Guidelines** | How to write and how to work | `CLAUDE.md`, `.claude/rules/`, skills | Followed most of the time |
| **3. Enforcement** | What must always or never happen | Hooks, permission rules, linters, sandbox | Enforced every time by Claude Code |
| **4. Verification** | Catch what the writer missed | Reviewer agents, quality gate, CI, human review | Independent eyes |

**The principle:**
- If a rule can have exceptions, it's a guideline.
- If it can never have exceptions, it's a hook or a deny rule.
- If a machine can't check it, a reviewer checks it.

### Permissions (`.claude/settings.json`)

| Group | Rules | Effect |
| --- | --- | --- |
| Deny: secrets | `Read`/`Edit` on `.env`, `.env.local`, `.env.development`, `.env.production`, `.env.*.local`, `secrets/**`, `**/*.pem`, `**/*.key` | Claude can't read or write them |
| Deny: guardrails | `Edit` on `.claude/settings.json`, `.claude/hooks/**`, `.claude/agents/**`, `.claude/skills/**`, and the scripts `approve-spec.sh`, `claude-loop.sh`, `quality-gate.sh`, `run-checks.sh`, `pr-diff.sh`, `selftest.sh` | Claude can't weaken its own checks or reviewers |
| Deny: bypasses | `git push --force`, `git push -f`, anything with `--no-verify`, running `approve-spec.sh` | No force pushes, no skipped git hooks, no self-approval |
| Ask | `Edit` on `.claude/quality.conf`, `CLAUDE.md`, `.github/workflows/**`; `git push`, `git reset --hard`, `git clean`, `git rebase`, `git stash`, `rm -rf`, `npm publish`, `pnpm publish`, `docker push`, `kubectl`, `terraform apply` | You confirm each one |

### Hooks

| Hook | When | What it does |
| --- | --- | --- |
| `session-start.sh` | Session start, resume, `/clear`, compaction | Records this branch's baseline once, kept across sessions and loop rounds, so checks cover all of Claude's work on the branch and none of yours. Reminds Claude of a protected branch, unconfigured or unverified settings, unfilled `CLAUDE.md` lines, the active spec and its progress notes. |
| `pre-edit.sh` | Before every Edit, Write, MultiEdit, NotebookEdit | Resolves `..`, symlinks and letter case, then blocks: secrets, lock files, git internals, guardrails, agents, skills, `PROTECTED_PATHS`, files outside the project; edits on protected branches or a detached HEAD; code while the active spec is unapproved; self-approval; moving the active-spec pointer off an unapproved spec. |
| `pre-bash.sh` | Before every shell command | Blocks the common shell routes around those rules: running the approval script, writing to specs, secrets, guardrails or planning state (redirects, `sed -i`, `perl -i`, `tee`, `cp`, `mv`, `rm`, interpreters); commits on protected branches; force pushes, `+refspec` pushes, remote branch deletion, pushes to protected branches. |
| `format-file.sh` | After every edit | Runs your `FORMAT_COMMAND` on the edited file. |
| `prompt-context.sh` | Every prompt you send | Adds the branch, the active spec and its status, and the setup state to the prompt, and tells Claude to route a request with no command the way `/do` does. Reads files only; never blocks. |
| `memory-only.sh` | Edits by the `reviewer` and `plan-critic` agents (set in their own frontmatter) | Allows writes only to that agent's memory folder. |
| `statusline.sh` | The status line, if you turned it on | One line: branch, spec and status, and the next command to type. |
| `stop-check.sh` | When Claude tries to finish | Lets Claude stop to ask (`NEEDS_INPUT:`), and does nothing on `spike/` branches. Otherwise it blocks finishing in these cases: code changed during planning or on a protected branch, by any route; checks not configured; slop in added lines; tests weakened or deleted; `run-checks.sh` failing. It skips re-running checks when nothing changed since the last pass. |

All hooks share `lib.sh`, so path handling, spec status and branch rules are identical everywhere. The hooks also run inside subagents, and they apply to the checkout Claude is actually working in: when a background session or an isolated subagent edits a worktree, the rules check that worktree's branch and spec, not the main checkout's.

---

## The planning gate and spec approval

The gate is active while `.claude/.state/active-spec` names a spec.

| Spec state | Claude can | Claude can't |
| --- | --- | --- |
| **No active spec** | Work normally (all other hooks apply) | — |
| **Draft** | Write the spec, progress notes, decision records, spike notes | Edit code; write `Status: approved`; run the approval script; move the active-spec pointer elsewhere |
| **Approved** | Write tests and code | Edit the spec (any edit makes it a draft again) |
| **Missing** (spec file gone) | — | Edit code; the gate fails closed until you restore the spec or drop the plan |

**How approval works:**
- `scripts/approve-spec.sh` records a hash of the spec's exact content in `.claude/.state/approvals`.
- The hooks treat a spec as approved only while its content still matches a recorded hash. Changing the spec, by anyone, makes it a draft again, and typing "approved" into it grants nothing.
- The script refuses specs that still contain unfilled `<...>` placeholders, unless you add `--force`.
- Run it **in your own terminal, outside Claude Code**. Claude is blocked from running it, and inside Claude Code the same guard could block you too.

The spec template (`specs/TEMPLATE.md`) has these sections:
- **The work:** problem, goals and non-goals, acceptance criteria, current state, design (with alternatives and decisions to record), edge cases.
- **Non-functional requirements:** security and privacy, performance, observability, compatibility, data and migration, configuration, dependencies, accessibility and i18n, documentation.
- **Delivery:** test plan, delivery (the PR sequence, or whether a spike is needed first), risks, rollout and rollback, tasks, open questions.
- **Critic notes.**

---

## What counts as slop

| Slop | Example | Caught by |
| --- | --- | --- |
| Over-engineering | Factories, interfaces and config for a 20-line feature | plan-critic, reviewer |
| Noise comments | `// Get the user` above `getUser()` | Reviewer |
| Defensive clutter | try/catch everywhere; null checks on values that can't be null | Reviewer |
| Fake completeness | `TODO: implement`, `pass`, mock data, `...rest of code` | Linter, Stop hook |
| Invented APIs | Methods that don't exist in the installed version | Typecheck, tests, reviewer |
| Duplication | A new helper when one already exists | Duplication tool, reviewer |
| Test gaming | Skipped or focused tests, weakened assertions, deleted tests | Linter, Stop hook, reviewer |
| Scope creep | Unrelated files reformatted or rewritten | Reviewer, your diff review |
| Leftovers | `console.log`, `debugger`, unused imports, dead code | Linter, Stop hook |
| Suppressed checks | `@ts-ignore`, `eslint-disable`, `noqa`, `type: ignore`, `--no-verify` | Linter, Stop hook, deny rule |
| Weakened safety nets | Lint rules switched off, test or CI config relaxed | Reviewer (treated as a blocker) |
| Vague report | "Implemented a robust, scalable solution", with no evidence | `CLAUDE.md` report format |

The Stop hook's text scan is a language-agnostic backstop. It looks for TODO-style markers inside comments, debug output, skipped or focused tests, and suppressions. Your **linter rules are the primary check**; `/expert-workflow:init` adds them for your stack. If a match is intentional (for example a TODO linked to a ticket), end that line with a `slop-ok: <reason>` comment so the reason stays visible to reviewers.

---

## The engineering standard (S1–S32) and rule coverage

The full standard ships as the `engineering-standards` skill. The plan-critic and reviewer load it in full, and every finding cites the section it breaks.

Enforcement levels, strongest first:
- **Gate:** Claude Code blocks the action.
- **Check:** a tool must pass.
- **Review:** an agent flags it.
- **Guide:** written instruction.
- **Human:** you decide.

| ID | Area | Strongest enforcement |
| --- | --- | --- |
| S1 | Understand before acting, instruction priority | Review (plan-critic verifies claims against the code) |
| S2 | Plan before coding, spikes, decision records | Gate (no code until the spec is approved) |
| S3 | Scope discipline, small PRs | Check (PR size limit) + Review |
| S4 | Follow the project's patterns | Check (linter, formatter) + Review |
| S5 | Readability | Check (complexity, length, nesting, magic numbers) + Review |
| S6 | Design principles and laws | Review |
| S7 | Architecture and layers | Check (import rules) + Review |
| S8 | Code smells | Check (duplication, size) + Review |
| S9 | AI-specific slop | Check (leftovers, suppressions) + Review (over-engineering) |
| S10 | Types and contracts | Check (no `any`, no blanket ignores) |
| S11 | Functional habits | Review |
| S12 | Error handling and robustness | Check (where the linter supports it) + Review |
| S13 | Testing | Check (tests pass, weakened tests blocked, changed-line coverage, mutation testing in CI) |
| S14 | Security | Gate (secrets unreadable) + Check (secret scan, audit, security lint) + Review |
| S15 | Data and database | Review + Human (migrations need approval) |
| S16 | Privacy, legal and compliance | Review |
| S17 | Performance | Review |
| S18 | Concurrency and distributed systems | Review |
| S19 | API design and compatibility | Check (docs must change with the public API) + Review |
| S20 | Observability | Review + `/release` verification |
| S21 | Reliability and operations | Human (deploy and rollback need confirmation) |
| S22 | Configuration and environment | Gate (secret files) + Review |
| S23 | Dependencies | Gate (lock files only via the package manager) + Check (audit) |
| S24 | Frontend, accessibility, i18n | Review (add an accessibility linter for a Check) |
| S25 | Git and pull requests | Gate (no edits or commits on protected branches, no force push, no `--no-verify`) + Check (PR size) |
| S26 | Documentation | Check (docs with API changes) + Review |
| S27 | Sustainability and refactoring | Check (weakened tests blocked) + Review |
| S28 | Team and collaboration | Guide |
| S29 | No hallucination | Check (typecheck, tests) + Review |
| S30 | Completeness | Check (placeholder scan) + Review |
| S31 | Tools, long tasks and verification | Check (can't finish with failing checks) |
| S32 | Safety and cost | Gate + Human |

Judgment-heavy rules, such as design and simplicity, can only be reviewed, never fully automated. That's why plan approval and the merge stay human.

---

## Configuration: `.claude/quality.conf`

The one file to tune per project. `/expert-workflow:init` fills it, verifies every command, and asks before each edit. Commands left empty are skipped; in full mode they fail if listed in `REQUIRED_CHECKS`.

| Field | Holds | Used by |
| --- | --- | --- |
| `SETUP_VERIFIED` | `yes` once every command has been run and works | Session-start reminder |
| `STACK` | Language, framework and versions | Reviewers, docs |
| `SOURCE_PATHS`, `TEST_GLOBS` | Where code and tests live | Checks, weakened-test detection |
| `CHECK_COMMANDS` | Fast typecheck, lint (with anti-slop rules) and tests, one per line | Stop hook |
| `FULL_CHECK_COMMANDS` | All tests with a coverage report | `/ship`, CI |
| `FORMAT_COMMAND` | Formats one file; `{file}` is replaced with its path | After every edit |
| `ARCHITECTURE_COMMAND` | Layer and import rules (dependency-cruiser, import-linter, …) | Quality gate |
| `DUPLICATION_COMMAND` | Duplicated-code threshold (jscpd, …) | Quality gate |
| `SECRETS_COMMAND` | Secret scan; `{files}` = changed files in fast mode | Quality gate |
| `AUDIT_COMMAND` | Dependency vulnerabilities | Quality gate, full mode |
| `COVERAGE_COMMAND` | Changed-line coverage against `BASE_BRANCH` (diff-cover, …) | Quality gate, full mode |
| `MUTATION_COMMAND` | Mutation testing (Stryker, mutmut, PIT, cargo-mutants) | CI, weekly |
| `REQUIRED_CHECKS` | Checks that must run in full mode (default `secrets audit pr-size docs`) | Quality gate |
| `BASE_BRANCH` | The branch PRs target (detected) | Quality gate, PR diff |
| `PROTECTED_BRANCHES` | Branches Claude may never edit (default `main master develop`) | Hooks |
| `PR_MAX_LINES` | Changed lines per PR, lock files excluded (default `400`) | Quality gate |
| `PUBLIC_API_GLOBS`, `DOCS_GLOBS` | When an API file changes, a docs file must change too | Quality gate |
| `PROTECTED_PATHS` | Extra files Claude may never edit (generated code, applied migrations) | Pre-edit hook |

`/setup-quality` also adds anti-slop linter rules to your linter config. It starts from the reference configs it carries for ESLint, Ruff, golangci-lint, dependency-cruiser and import-linter, and uses the equivalent tools for other languages. The rules cover: no debug output, no TODO comments, no skipped or focused tests, no blanket suppressions, limits on complexity, function length, parameters and nesting, and no typing escape hatches. Existing code that fails a new rule is listed as follow-up work, not fixed in the same change.

---

## Commands, agents, hooks and scripts

### Commands (skills)

| Command | What it does |
| --- | --- |
| `/do <request>` | The one to remember. Chooses the workflow for a plain-words request, says which and why, then follows that skill. With no request: shows branch, spec status, checks and PR state, and the exact next thing to type |
| `/expert-workflow:init` | Installs or upgrades the workflow in a project: branch, install, detect, self-test, verify, approve, apply, commit |
| `/setup-quality` | Verifies and completes `.claude/quality.conf`, linter rules, architecture config, `CLAUDE.md`, rule files and CI setup. Rerun it after a stack change |
| `/plan <what and why>` | Branch → research → spec from the template → decision records → plan-critic → asks you to approve |
| `/spike <question>` | Time-boxed throwaway prototype on a `spike/` branch; findings go to `docs/spikes/`, and the code is never shipped |
| `/feature` | Approved spec → failing acceptance tests → tasks with checkpoint commits and progress notes → checks and quality gate → up to 3 review rounds → report mapping each criterion to its test |
| `/bugfix <symptom>` | Branch → reproduce with a failing test → root cause → smallest fix → review |
| `/refactor <goal>` | Characterization tests → plan → small, behavior-preserving committed steps → review |
| `/ship` | Full checks and quality gate, PR size and docs check, clean commits, PR with verification notes; never merges |
| `/address-review` | Reads every PR comment and CI result, fixes or explains each, replies, pushes with your confirmation |
| `/release` | Pre-release checklist, deploy with confirmation, production verification, rollback if unhealthy, postmortem |
| `/learn <correction>` | Turns a mistake into one rule in the right place (`CLAUDE.md`, a rule file, a hook or a deny rule) |
| `/review [focus]` | Runs the `reviewer` subagent on the whole pull request and waits for the findings. The active spec, the branch's commits and `scripts/pr-diff.sh` are loaded into it automatically, so it never reviews a partial diff. `/review security` reviews S14 and S16 only. The build commands call it for you |
| `/critique [spec]` | Runs the `plan-critic` subagent on the active spec (loaded automatically) and waits for the verdict. `/plan` calls it for you |
| `/deep-review [focus]` | A workflow for large or high-risk pull requests: five reviewers with different focuses work in parallel, then a separate agent tries to disprove each finding, and you get only the findings that survive. Costs several times a `/review` |
| `engineering-standards` | The full S1–S32 standard, loaded by the agents. Hidden from the `/` menu |

### Agents

Both agents are read-only (`Read, Grep, Glob`), load the full standard, skip style, and are told never to invent issues. Claude can't edit them. Each has **project memory** (`.claude/agent-memory/<agent>/MEMORY.md`, committed with the code): after a review it notes patterns worth remembering about this codebase, such as a mistake made here before or a false alarm to avoid, and reads them at the start of the next review. Memory gives an agent Write and Edit, so an agent-scoped hook (`memory-only.sh`) limits both to that agent's own memory folder.

| Agent | Job | Output |
| --- | --- | --- |
| `plan-critic` | Checks the spec against the code at high effort. Looks for what to cut, simpler designs, untestable criteria, broken callers, missing non-functional answers, PRs to split and spikes needed. | `Verdict: ready` or `needs changes`, plus findings citing S-sections |
| `reviewer` | Checks the whole PR (from `scripts/pr-diff.sh`) against the spec and every applicable section of the standard. Treats weakened linters, tests or CI as blockers, and runs a second security and privacy pass for risky changes. | `[blocker\|major\|minor] S<id> file:line: problem → fix`, plus the sections checked |

To reduce shared blind spots, set `model:` in the reviewer (or `REVIEW_MODEL` in the loop) to a different model than the one writing code.

### Scripts

| Script | Purpose |
| --- | --- |
| `scripts/approve-spec.sh` | Human-only spec approval; records the content hash. Refuses unfilled placeholders unless `--force` |
| `scripts/run-checks.sh [--full]` | Runs `CHECK_COMMANDS` (or `FULL_CHECK_COMMANDS`); the same script locally and in CI |
| `scripts/quality-gate.sh [--full]` | Architecture, duplication, secrets, PR size and docs; full mode adds all checks, audit and changed-line coverage. Always fails on `spike/` branches |
| `scripts/pr-diff.sh` | The whole pull request (committed, uncommitted and new files since the branch left `BASE_BRANCH`): what every review sees |
| `scripts/claude-loop.sh specs/<name>.md` | The unattended inner loop (below) |
| `scripts/selftest.sh` | 91 attack cases against the guardrails in a throwaway repository; needs only git, jq and perl |

### Area rules (`.claude/rules/`)

These load only when Claude works on matching files. `/setup-quality` adapts their `paths:` and library names to your project, and deletes rule files for areas you don't have.

| File | Covers |
| --- | --- |
| `api.md` | Validation at the boundary, error format, backward compatibility, pagination, idempotency, authorization, API spec, no sensitive logging |
| `frontend.md` | Design-system reuse, loading/empty/error states, accessibility, i18n, state, performance |
| `database.md` | New migrations only, reversibility, constraints, indexes, no N+1, transactions, parameterized queries, decimal money, UTC |
| `testing.md` | Behavior over implementation, edge and failure paths, boundary-only mocks, determinism, tests that can fail, no weakening, regression tests |
| `security.md` | Secrets via env, `.env.example`, least privilege, no disabled protections, password hashing, rate limits, non-root containers |

---

## Claude Code features the kit uses

Each feature does a specific job in the workflow:

| Feature | What the kit uses it for | Where |
| --- | --- | --- |
| **Skills** with argument hints | Every command shows what to type after it; `engineering-standards` is hidden from the menu because only the agents need it | `.claude/skills/` |
| **Dynamic context in skills** (`` !`cmd` ``) | `/do` loads the branch, spec status, setup state and PR state before Claude reads your request; `/review` and `/critique` load the full diff and spec, so nothing depends on Claude copying them correctly | `do`, `review`, `critique` |
| **Subagents** | `plan-critic` and `reviewer` are read-only, preload the standard, and run at high effort. `/plan` sends parallel **Explore** subagents to research callers, helpers and library versions | `.claude/agents/`, `plan` |
| **Skills that run in a subagent** (`context: fork`) | `/review` and `/critique` run their agent with the context loaded and **wait** for the result (`background: false`), so the build loop can act on findings in the same turn | `review`, `critique` |
| **Subagent memory** (`memory: project`) | The review agents remember this codebase's recurring problems across sessions, limited to their own folder by an agent-scoped hook | `.claude/agent-memory/` |
| **Interactive questions** (`AskUserQuestion`) | Clarifying the request in `/plan`, choosing a workflow in `/do`, approving setup, refactor plans, opening the PR, deploys and rollbacks. `NEEDS_INPUT:` remains the fallback when no one is there to answer | Most skills, `CLAUDE.md` |
| **Hooks** | Guardrails before every edit and command, formatting after edits, the finish check, and a `UserPromptSubmit` hook that gives every prompt the workflow state | `.claude/settings.json` |
| **Background sessions** (`claude --bg`) and **worktrees** | `/do … in the background` starts independent work (a bugfix, refactor, spike or plan) in its own session and worktree, and asks to be told when it goes idle | `do` |
| **Cross-session messaging** (`SendMessage`) | Your session is notified when a background session finishes; sessions can pass findings to each other instead of editing each other's worktrees | `do`, `CLAUDE.md` |
| **Dynamic workflows** | `/deep-review`: parallel reviewers with different focuses, then adversarial verification of every finding | `.claude/workflows/` |
| **`/goal`** | Lets an approved spec run to completion in your current session: `/goal every acceptance criterion in specs/x.md has a passing test and scripts/quality-gate.sh passes`. The kit's finish check still applies on every turn | `do` suggests it |
| **Status line** | Always shows where you are and what to type next (opt-in during init) | `statusline.sh` |
| **Effort levels** | `/plan` runs at `xhigh`; the review agents at `high` | skill and agent frontmatter |

**Not switched on: agent teams.** They're experimental (`CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1`) and change how Claude delegates for the whole session, so the kit leaves them to you. They suit two jobs well:

```
Users report the app exits after one message. Spawn 4 teammates to investigate different
hypotheses and try to disprove each other's theories; report the one that survives.

Spawn three teammates using the reviewer agent type to review this PR: one for security,
one for performance, one for test coverage.
```

---

## Background sessions and parallel work

| You want to… | Do this |
| --- | --- |
| Start independent work without leaving this session | `/do fix the flaky date test in the background`. Claude confirms, then runs `claude --bg --worktree <name> --name <name> "/bugfix …"`. The new session works in `.claude/worktrees/<name>/` on its own branch, with the same guardrails |
| Watch, answer or stop background sessions | `claude agents` (or `claude attach <name>`, `claude logs <name>`) |
| Build the approved spec while you do something else | `/bg build it` sends this session to the background in the same checkout; or run `scripts/claude-loop.sh specs/<name>.md` in a terminal |
| Let it keep going until done, in this session | `/goal every acceptance criterion in specs/<name>.md has a passing test and scripts/quality-gate.sh passes` |
| Try something without derailing the current work | `/subtask <task>` forks the conversation into a background subagent; `/btw <question>` asks a side question |
| Copy this conversation into a second session | `/fork <what the copy should do>` |

Rules that keep parallel work safe:
- A background session starts from the base branch, so the kit must be committed there (merge the setup PR first).
- Approvals are shared by every worktree. Each worktree keeps its own active spec, baseline and check cache.
- No session may edit another session's worktree (`pre-edit.sh` blocks it); sessions message each other instead.
- `.claude/worktrees/` is git-ignored, so worktrees never show up as changes in your main checkout.

---

## The unattended inner loop

```bash
scripts/claude-loop.sh specs/<name>.md
```

The loop implements an **approved** spec without you watching. Each round has three phases:

| Phase | What happens |
| --- | --- |
| Implement | A fresh `claude -p` session implements the spec (round 1) or fixes the previous round's problems, with all hooks active |
| Checks | The script itself runs the Stop hook's checks and the quality gate |
| Review | A fresh reviewer session gets the spec and the full PR diff, generated by the script rather than by the implementer |

| Exit | Meaning |
| --- | --- |
| `0` | Checks pass and the reviewer found no blocker or major issue; minor findings are listed |
| `3` | Needs you: Claude wrote `NEEDS_INPUT:`, a round repeated the previous problems, an implement run failed, a review didn't complete (a crashed review never counts as a pass), or the rounds ran out |
| `1` | Refused: spec not approved or changed since approval, checks not configured, not a git repository, or Claude Code missing |

Settings (environment variables):

| Variable | Default | Meaning |
| --- | --- | --- |
| `MAX_ROUNDS` | 4 | Rounds before handing back to you |
| `ROUND_BUDGET` | 5 | USD cap for each Claude call |
| `IMPL_TURNS` | 80 | Max turns for each implement call |
| `REVIEW_TURNS` | 40 | Max turns for each review call |
| `PERMISSION_MODE` | `auto` | Permission mode for the implementer |
| `IMPL_MODEL` | (your default) | Model for the implementer |
| `REVIEW_MODEL` | (your default) | Model for the reviewer; a different one catches different mistakes |

It works on a feature branch (creating one if needed) and makes checkpoint commits; it never pushes or merges. Logs for every round go to `.claude/loop-logs/`. Watch the first few runs before trusting it with larger specs.

---

## CI and branch protection

`/expert-workflow:init` installs three workflows and fills in their setup steps for your stack:

| Workflow | Trigger | What it does |
| --- | --- | --- |
| `quality.yml` | Every pull request | `scripts/quality-gate.sh --full`: all tests with coverage, architecture, duplication, secrets in the whole history, dependency audit, changed-line coverage, PR size, docs |
| `quality.yml` (mutation job) | Weekly, or on demand | `MUTATION_COMMAND`: proves the tests fail when the code is wrong |
| `claude-review.yml` | PR opened, updated, reopened, ready for review | AI code review with inline comments (official code-review plugin) |
| `claude.yml` | A comment containing `@claude` | Claude answers, fixes or implements on the PR or issue |

The Claude workflows need the Claude GitHub App and an `ANTHROPIC_API_KEY` (or `CLAUDE_CODE_OAUTH_TOKEN`) secret. The quickest way is `/install-github-app` in Claude Code.

**Protect `main`** (GitHub → Settings → Branches), which is the final gate that neither Claude nor a hook can bypass:
- require a pull request,
- require the "Quality gate" check to pass,
- require at least one human approval,
- block force pushes.

---

## What init installs

| Path | Purpose | Owned by |
| --- | --- | --- |
| `CLAUDE.md` | Project facts and how to work; merged into yours if you have one | You |
| `.claude/quality.conf` | Commands and limits for this project | You (Claude edits with your approval) |
| `.claude/settings.json` | Permissions and hooks; merged into yours | You |
| `.claude/rules/*.md` | Area rules loaded per path | You |
| `.claude/hooks/` | `lib.sh`, `session-start.sh`, `prompt-context.sh`, `pre-edit.sh`, `pre-bash.sh`, `format-file.sh`, `stop-check.sh`, `memory-only.sh`, `statusline.sh` | Kit |
| `.claude/agents/` | `plan-critic.md`, `reviewer.md` | Kit |
| `.claude/skills/` | All the commands above, plus `engineering-standards` and `setup-quality` | Kit |
| `.claude/workflows/deep-review.js` | The `/deep-review` workflow | Kit |
| `.claude/agent-memory/` | What the review agents learned about this codebase (created as they work; commit it) | Agents |
| `.claude/settings.local.json` | The status line, only if you said yes (personal, not committed) | You |
| `.claude/.gitignore` | Keeps session state, loop logs, worktrees and personal settings out of git | Kit |
| `specs/TEMPLATE.md` | Spec template | You |
| `docs/adr/TEMPLATE.md` | Decision record template | You |
| `scripts/` | The scripts above | Kit |
| `.github/workflows/` | `quality.yml`, `claude.yml`, `claude-review.yml` | You |
| `.gitignore` | Adds `specs/*.progress.md` | You |

Upgrades replace **kit-owned** files and never touch **your** files.

---

## Upgrading

```bash
claude plugin update expert-workflow@anti-slop
```

Then run `/expert-workflow:init` in each project. It detects the existing setup and replaces only the kit-owned files (hooks, scripts, agents, skills, workflows), keeping your settings, rules, `CLAUDE.md` and CI workflows. New hooks are merged into your `settings.json`. Because your `CLAUDE.md` is kept, init lists the kit's newer "How to work here" lines that yours lacks and offers to add them.

Without the plugin, from a clone of this repository:

```bash
./install.sh /path/to/project            # install and pre-fill
./install.sh /path/to/project --upgrade  # update kit-owned files only
```

The installer validates `settings.json` and `quality.conf` before changing anything, so a problem never leaves a half-finished install. It's safe to re-run: a second run changes nothing.

---

## Troubleshooting

| Problem | Fix |
| --- | --- |
| Hooks don't run | Install `jq` and `perl`; accept the workspace trust dialog; restart Claude Code; check `/hooks` |
| Every edit is blocked | You're on a protected branch or a detached HEAD: `git switch -c feat/<name>` |
| "jq is not installed" | Install jq; the guardrails fail closed without it |
| Code edits blocked during a feature | The active spec is a draft or changed since approval: review it and run `scripts/approve-spec.sh`, or delete `.claude/.state/active-spec` yourself to leave planning mode |
| Claude needs to change an approved spec | It stops with `NEEDS_INPUT:`; edit the spec yourself and re-approve |
| "Checks not configured" | Run `/setup-quality` |
| Stop hook is slow | Make `CHECK_COMMANDS` faster (changed-files tests); keep the full suite in `FULL_CHECK_COMMANDS` |
| A new linter rule fails on old code | Keep it as a warning or scope it to new code; track the old violations as debt |
| Stop hook keeps blocking an intentional match | End that line with `slop-ok: <reason>` |
| A test really should lose assertions | Claude explains with `NEEDS_INPUT:`; you decide |
| Quality gate fails on PR size | Split the work; the spec's delivery section lists the PR sequence |
| Stop hook gives up after repeated blocks | Claude Code ends the turn after 8 blocked stops in a row; read the last output, then fix or re-prompt |
| The loop exits with 3 | Read the last round's files in `.claude/loop-logs/` |
| Claude ignores a rule | Check `/context all`; shorten `CLAUDE.md`; turn a no-exceptions rule into a hook or linter rule |
| Reviewer reports trivial issues | Keep "skip style" and "don't invent issues" in its instructions |
| Too many permission prompts | Run `/fewer-permission-prompts` |
| Marketplace add fails on a private repo | `export CLAUDE_CODE_PLUGIN_PREFER_HTTPS=1` and make sure your git login can read the repo |
| A question from Claude never closes | Questions wait for your answer. To let Claude carry on after a while, set `askUserQuestionTimeout` (for example `5m`) in `/config` |
| A background session's edits are all blocked | It's on a protected branch or its spec isn't approved. Attach with `claude attach <name>` and check; approvals are shared, so run `scripts/approve-spec.sh` from that worktree or the main checkout |
| `/deep-review` isn't available | Dynamic workflows must be on (paid plans; on Pro turn them on under Dynamic workflows in `/config`). Use `/review` instead |
| Unsure whether the guardrails work on your machine | Run `scripts/selftest.sh` in the project; all 91 cases must pass |

---

## Known limits

- **The shell guard can be worked around.** It matches common command patterns, so it stops the usual routes, not a determined workaround. The Stop hook's backstops, the sandbox, CI and human review cover the rest. "Gate" in the coverage table means blocked for the edit tools and the common shell routes.
- **The slop scan is a pattern backstop.** Over-engineering, duplication and invented APIs are caught by reviewers, which are AI and not guaranteed.
- **The weakened-test check counts assertion lines.** Merging several assertions into one is flagged; Claude explains with `NEEDS_INPUT:` and you decide.
- **Hooks may need a restart.** They might switch on only after you restart Claude Code; init works either way and tells you to restart.
- **Each worktree has its own active spec.** Approvals are shared across worktrees, but the planning gate in a background session follows that session's spec, not the one in your main checkout.
- **Built for the current Claude Code.** The subagent skills, project memory, workflows, background sessions and the prompt hook use features from late 2026. The guardrail scripts are tested (`scripts/selftest.sh`), but these features were written from the documentation and haven't been run in a live session by this kit's tests; report anything that misbehaves.
- **Some things stay human.** Keep human review for anything high-risk: auth, payments, data migrations, infrastructure.

---

## Developing this plugin

```
.claude-plugin/plugin.json        plugin manifest (name, version, license)
.claude-plugin/marketplace.json   the "anti-slop" marketplace listing this plugin
.claude-plugin/icon.png           listing icon
skills/init/SKILL.md              the /expert-workflow:init command
install.sh                        installer: copy, merge, detect, self-test
kit/                              everything init installs into a project
.github/workflows/ci.yml          self-test on Linux and macOS (bash 3.2), shellcheck, JSON/YAML checks
```

Before a release:

```bash
kit/scripts/selftest.sh                                  # 91 cases, all must pass
shellcheck -x -S warning install.sh kit/.claude/hooks/*.sh kit/scripts/*.sh
claude plugin validate --strict .                        # must print "Validation passed"
```

Then bump `version` in `.claude-plugin/plugin.json` and push; users get it with `claude plugin update expert-workflow@anti-slop`.

Every guardrail change needs a new case in `kit/scripts/selftest.sh` that tries to break it.

## License

MIT. See [LICENSE](LICENSE).
