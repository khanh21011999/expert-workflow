# Expert Workflow for Claude Code

[![Kit CI](https://github.com/khanh21011999/expert-workflow/actions/workflows/ci.yml/badge.svg)](https://github.com/khanh21011999/expert-workflow/actions/workflows/ci.yml)

A Claude Code plugin that makes Claude work the way a senior engineer works, and keeps AI slop out of your main branch.

Once a project is set up, Claude:

- **plans before it codes.** `/spec` works in Claude Code's plan mode, where nothing can be edited, and the spec is written only after you approve the plan.
- **checks its work with your project's own tools.** Your typecheck, linter, tests, coverage, secrets scan and dependency audit, listed in `AGENTS.md` and run the same way in CI.
- **is reviewed by someone who didn't write the code.** Read-only reviewer subagents check the whole pull request against your spec and a 32-section engineering standard. Claude Code's own `/code-review`, `/simplify` and `/security-review` add their checks on top.
- **can't call it done without evidence.** A built-in agent hook checks the session transcript and sends Claude back to work if it claims success without having actually run passing checks, weakened tests, left placeholders, or marked a spec approved without your approval.
- **works on a branch in small, reviewed pull requests,** and you merge.

> **Judgement over scripts.** Code quality can't be judged by pattern-matching shell scripts: they miss real problems, flag harmless code, and break. This kit uses one small script, which only tracks what each session changed. Everything else is Claude Code's own features (plan mode, subagents, permissions, the sandbox, prompt hooks), your project's real tools, independent review, and you.

---

## Contents

1. [Quick start](#quick-start)
2. [The anti-slop flow](#the-anti-slop-flow)
3. [Workflows and their pipelines](#workflows-and-their-pipelines)
4. [The workflow, step by step](#the-workflow-step-by-step)
5. [Commands](#commands)
6. [What keeps the quality up](#what-keeps-the-quality-up)
7. [The session tracker](#the-session-tracker)
8. [Agents](#agents)
9. [Claude Code features the kit uses](#claude-code-features-the-kit-uses)
10. [Background sessions and parallel work](#background-sessions-and-parallel-work)
11. [The engineering standard (S1–S32)](#the-engineering-standard-s1s32)
12. [What init installs](#what-init-installs)
13. [Upgrading](#upgrading)
14. [Troubleshooting](#troubleshooting)
15. [Known limits](#known-limits)
16. [Developing this plugin](#developing-this-plugin)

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

If adding the marketplace fails on authentication (a private repository), run `export CLAUDE_CODE_PLUGIN_PREFER_HTTPS=1` and try again.

**Requirements:** git 2.23 or later, bash and `jq`, on macOS, Linux or WSL2.

### 2. Set up a project (once per project)

Open Claude Code in your project and run:

```
/expert-workflow:init
```

Claude then:

1. **Branches.** Creates `chore/expert-workflow`, so the setup is its own reviewable change.
2. **Asks three questions.** Whether to show the workflow status line and turn on Claude Code's sandbox (both personal settings), and whether to add Claude's GitHub workflows (a review on every PR and `@claude` in comments; off unless you want them).
3. **Installs.** Copies the kit without overwriting your files; your `.claude/settings.json` and `AGENTS.md` are merged, not replaced.
4. **Sets up your quality tools.** Reads the project, then proposes the commands (checks, full checks, format), the anti-slop linter rules, architecture rules and CI steps. **Every command is run once before it's written down.** You approve the proposal.
5. **Drafts `AGENTS.md`.** Project, architecture and conventions, with anything inferred marked for you to confirm.
6. **Commits** the setup as one change, and suggests protecting your base branch on GitHub.

Then restart Claude Code so the session tracker and the finish check load.

### 3. Work: the one command to remember

```
/do <what you want, in plain words>
```

`/do` picks one of 19 workflows, says which and why, and follows that workflow's own pipeline. Every request gets one: a question goes to `/explain`, "find what to clean up" to `/audit`, "why is it slow" to `/investigate`, a feature to `/spec`, and so on (see [Workflows and their pipelines](#workflows-and-their-pipelines)). When two fit, it asks you which. Type `/do` on its own to see where things stand and exactly what to type next. A plain request with no command is routed the same way.

A feature, start to finish:

```
/do Let users reset their password by email. The link expires after 30 minutes and works once.
```

Claude plans in plan mode, asks you what it can't infer, has the plan critiqued, and shows it for approval. After you approve, it writes the spec. Then `/do build it`, and `/do ship it`. A bug is just `/do <the symptom>`.

---

## The anti-slop flow

How a change moves from idea to `main`, and who decides at each step:

```mermaid
flowchart TD
    A([Your request: /do or plain words]) --> B{"/do picks the workflow"}
    B -->|new feature, schema, API| P["/spec in plan mode<br/>read-only research, questions,<br/>parallel Explore subagents"]
    B -->|bug| F["/bugfix<br/>failing test first, smallest fix"]
    B -->|cleanup| R["/refactor<br/>characterization tests, small steps"]
    B -->|uncertain| S["/spike<br/>throwaway, never merged"]
    B -->|"faster, upgrade, tests, docs/CI"| O["/optimize, /migrate,<br/>/test, /chore"]
    B -->|production down| H["/hotfix<br/>stop the damage, smallest fix"]
    B -->|"question, audit, why, A or B"| U["/explain, /audit,<br/>/investigate, /decide<br/>read-only, evidence at file:line"]
    U -->|you pick what to act on| B
    S --> P
    P --> C["/critique<br/>plan-critic subagent attacks the draft"]
    C --> AP{"You approve the plan<br/>(plan mode approval)"}
    AP -->|changes| P
    AP -->|approved| W["Spec written: Status approved"]
    W --> I["/feature<br/>acceptance tests first,<br/>small commits, progress notes"]
    F --> K
    R --> K
    O --> K
    H --> K
    I --> K["Run the Checks from AGENTS.md"]
    K -->|fail| I
    K -->|pass| RV["/spec-review<br/>reviewer subagent, whole PR"]
    RV -->|blocker or major| I
    RV -->|clean| SH["Full checks, PR size, docs<br/>then the built-in /ship<br/>opens and watches the PR"]
    SH --> CI["CI runs the same Full checks<br/>+ Claude PR review"]
    CI --> M{"You merge<br/>(branch protection)"}
    M --> RL["/release and /learn"]
```

What happens every time Claude acts, and what stops it:

```mermaid
flowchart LR
    subgraph Act["Claude acts"]
        E[Edits a file]
        X[Runs a command]
        D[Says it is done]
    end
    E --> PR1{"Permission rules"}
    PR1 -->|secrets, kit files, settings| BL1[Denied]
    PR1 -->|AGENTS.md, CI workflows| ASK1[Asks you]
    PR1 -->|in plan mode| BL2[Not allowed until you approve]
    X --> PR2{"Permission rules + sandbox"}
    PR2 -->|force push, --no-verify| BL3[Denied]
    PR2 -->|push, reset, rm -rf, deploy| ASK2[Asks you]
    PR2 -->|writes outside the project| BL4[Blocked by the sandbox]
    D --> FC{"Finish check<br/>(agent hook, reads the transcript)"}
    FC -->|checks not actually run or failing,<br/>weakened tests, placeholders,<br/>spec approved without you| BACK[Back to work, with the reason]
    FC -->|a question to you, or blocked| OK1[Stops and asks you]
    FC -->|evidence shown| OK2[Done]
```

---

## Workflows and their pipelines

Every request maps to one workflow, and each workflow runs its own pipeline. `/do` picks it; you can also type the command yourself. **You** marks where you decide; → marks the hand-off to the next workflow.

**Understand** — read-only: these never edit code, and end by naming the workflow that would act on what they found.

| Workflow | For | Pipeline |
| --- | --- | --- |
| `/explain` | How does X work, where is Y, why Z | Clarify the question → parallel Explore subagents → verify every claim in the code → answer with file:line → next step |
| `/audit` | Find what to clean up, speed up, test or secure | Scope, focus and whether to include uncommitted work (**you**) → one subagent per focus in parallel → verify each finding → rank by impact and effort → report in `docs/audits/` → **you** pick findings → `/refactor`, `/optimize`, `/bugfix`, `/test` or `/spec` |
| `/investigate` | Something is wrong and the cause is unknown | Symptom and scope → reproduce → hypotheses → evidence (logs, profiles, git history, bisect) → one root cause that explains everything → note in `docs/investigations/` → `/bugfix`, `/optimize`, `/hotfix` or `/spec` |
| `/decide` | A or B, which approach | Question and constraints (**you**) → research the options and current docs → 2–3 options with trade-offs → `/critique` → recommendation → **you** choose → ADR in `docs/adr/` → `/spec` |
| `/spec-review`, `/critique` | Review a PR or a plan | Load the spec and the whole PR (or the draft) → read-only subagent → findings by severity → fixed in the calling workflow |

**Change** — on a branch, checked with your tools, reviewed by someone who didn't write it.

| Workflow | For | Pipeline |
| --- | --- | --- |
| `/spec` → `/feature` | New features, schema, public API, several modules | Plan mode → questions (**you**) → parallel research → draft spec → `/critique` → **you** approve → acceptance tests first → tasks with checkpoint commits → checks → `/spec-review` (up to 3 rounds) → ship |
| `/breakdown` | A big initiative that is several specs | Goals and constraints (**you**) → map the system → thin vertical slices → order by dependency and risk → `/critique` → **you** approve → plan in `docs/plans/` (and issues if you want) → first `/spike` or `/spec` |
| `/bugfix` | A bug with a known or findable cause | Branch → failing test that reproduces it → root cause → smallest fix → checks → `/spec-review` → ship |
| `/hotfix` | Production is broken now | Assess impact and recent changes → stop the damage: roll back or flag off (**you**) → smallest fix branched from what's deployed → fast review → release (**you**) → back-merge → blameless postmortem |
| `/refactor` | Simpler code, same behavior | Goal and steps → **you** approve → characterization tests → small steps with checks after each → `/spec-review` → ship |
| `/optimize` | Faster, smaller, cheaper | Target and budget (**you**) → baseline numbers → profile the hotspot → one change → measure again → keep or revert → regression benchmark → `/spec-review` → ship with a before/after table |
| `/migrate` | Upgrade a dependency, framework or runtime | Target version → changelogs and breaking changes that hit this code → steps (**you** approve) → one step at a time with checks green → rollback note → `/spec-review` → ship (a PR per step if large) |
| `/test` | Add or improve tests | Coverage baseline → behaviors and risky paths ranked by risk → behavior tests → prove each can fail → coverage after → `/spec-review` → ship; bugs found → `/bugfix` |
| `/chore` | Docs, config, CI, tooling, scripts | Branch → change → only the checks that apply → review if config or CI → ship |
| `/spike` | A question only an experiment answers | Question and time box → `spike/` branch → prototype → measure → write-up in `docs/spikes/` → **you** decide → `/spec` or drop |

**Deliver**

| Workflow | Pipeline |
| --- | --- |
| Ship it (`/do ship it`) | Full checks → PR size → docs updated? → **you** confirm the push → built-in `/ship` opens and watches the PR |
| `/address-review` | Fetch every comment and CI result → fix or explain each → checks → **you** approve the replies → push |
| `/release` | Pre-release checks → **you** confirm the deploy → deploy → verify in production → roll back (**you**) if unhealthy |
| `/learn` | The correction → the right place for it → one rule → **you** confirm |

How `/do` chooses:
- There is no "no workflow". A pure question is `/explain`; an unclear request gets a multiple-choice question, not a guess.
- A bug with an unknown cause starts with `/investigate`; one in production now is `/hotfix`; one whose fix needs a design change is `/spec`.
- More than one small PR of work is `/spec`; several specs is `/breakdown`.
- When two workflows fit and the choice matters, it asks you, with its recommendation first.
- If you have uncommitted changes, it asks whether they belong to this request before starting a branch or a review.

---

## The workflow, step by step

| Step | What happens | Command | Who decides |
| --- | --- | --- | --- |
| **1. Explore** | Claude reads the code before writing anything. Give it what it can't see: tickets, logs, screenshots, constraints. | plain prompt | `AGENTS.md` |
| **2. Plan** | In plan mode (no edits possible), Claude asks what it can't infer, researches callers, helpers and installed library versions with parallel Explore subagents, and drafts a spec from the template: acceptance criteria, design, edge cases, non-functional requirements, PR plan, rollback. | `/spec` or `/do <feature>` | Claude |
| **3. Critique** | The read-only plan-critic attacks the draft: what to cut, simpler designs, untestable criteria, broken callers, missing edge cases. | automatic in `/spec` | `plan-critic` |
| **4. Approve** | Claude shows the plan with Claude Code's plan approval. You approve it or say what to change. Only then is the spec written, as `Status: approved`. | plan approval | **You** |
| **5. Implement** | One failing test per acceptance criterion first, then the tasks in order, each with a check and a checkpoint commit, with progress notes. | `/do build it` or `/goal …` | Claude |
| **6. Verify** | The Checks command after every change; the Full checks before a PR. The finish check won't accept "done" without the evidence. | automatic | Your tools, the finish check |
| **7. Review** | A fresh read-only reviewer checks the whole pull request against the spec and the standard. Blockers go back to step 5, for at most 3 rounds. | `/spec-review` (automatic in the build commands) | `reviewer` |
| **8. Ship** | Full checks, PR size and docs; then Claude Code's built-in `/ship` commits, pushes, opens the PR (each criterion mapped to its test) and watches it for review feedback. `/address-review` answers every comment. | `/do ship it`, `/ship` | **You** confirm the push; CI |
| **9. Merge** | CI runs the same Full checks; branch protection requires a green run and an approval. | GitHub | **You** |
| **10. Release and learn** | Deploy with your confirmation, verify in production, roll back if unhealthy. Each mistake you correct becomes a rule. | `/release`, `/learn` | **You** |

**Planning deserves the most effort.** `/spec` runs at the highest effort level. As a rule of thumb (not a measured figure), spend about 40% of a feature on the plan, 30% on implementing and 30% on review.

---

## Commands

You only need `/do`. The others are there when you want to pick the workflow yourself; each shows a hint of what to type after it in the `/` menu.

| Command | What it does |
| --- | --- |
| `/do <request>` | **The one to remember.** Chooses the workflow, says which and why, then follows it. Alone: where things stand and the next thing to type. `… in the background` starts a separate session |
| `/expert-workflow:init` | Installs or upgrades the workflow in a project |
| `/setup-quality` | Sets up the project's quality tools and the Commands in `AGENTS.md`, running each one; rerun after a stack change |
| `/spec <what and why>` | Plan mode → questions → research → spec draft → `/critique` → your approval → spec written |
| `/feature` | Build the approved spec: acceptance tests first, small commits, checks, up to 3 review rounds, a criterion-to-test report |
| `/bugfix <symptom>` | Branch → failing test that reproduces it → root cause → smallest fix → review |
| `/refactor <goal>` | Characterization tests → your approval of the steps → small behavior-preserving commits → review |
| `/spike <question>` | Time-boxed throwaway prototype on a `spike/` branch; the write-up in `docs/spikes/` is what's kept |
| `/explain <question>` | Read-only answer about the code, every claim with file:line |
| `/audit <area and focus>` | Read-only audit by parallel subagents, findings verified and ranked, report in `docs/audits/`; you pick what to fix |
| `/investigate <symptom>` | Reproduce → hypotheses → evidence → root cause; hands off the fix |
| `/decide <question>` | 2–3 options with trade-offs, critiqued; your choice recorded as an ADR |
| `/breakdown <initiative>` | Splits big work into ordered, shippable slices; plan in `docs/plans/` |
| `/hotfix <incident>` | Stop the damage first, smallest fix from what's deployed, release with you, postmortem |
| `/optimize <target>` | Baseline → profile → one change at a time, measured → keep only what the numbers support |
| `/migrate <to what>` | Breaking changes first, then small steps with checks green after each |
| `/test <area>` | Behavior tests for risky untested paths, each proven able to fail; coverage before and after |
| `/chore <change>` | Docs, config, CI or tooling on a branch, with the checks that apply |
| `/spec-review [focus]` | The reviewer subagent on the whole pull request against your spec and the standard, with both loaded automatically; waits for the findings. `/spec-review security` reviews S14 and S16 only |
| `/critique [spec]` | The plan-critic subagent on a draft or the active spec; waits for the verdict |
| `/address-review` | Answers every PR comment: fixes it or explains why not; asks before sending replies |
| `/release` | Pre-release checks, deploy and rollback only after you choose to, verification in production |
| `/learn <correction>` | Turns a mistake into one rule in the right place: `AGENTS.md`, a rule file, a permission rule or a linter rule |

Claude Code's own commands fit around these; the kit uses them instead of making its own:

| Built-in | When |
| --- | --- |
| `/ship` | After the Full checks pass: commits, pushes, opens the pull request and watches it for review feedback. `/do ship it` runs the checks first, then this |
| `/code-review max` or `/code-review ultra` | Large or risky pull requests: a deeper review for correctness bugs (`ultra` runs many agents in the cloud and may be charged) |
| `/simplify` | After a review flags duplication or complexity: four agents look for reuse, simplification, efficiency and the right abstraction, and apply fixes |
| `/security-review` | Changes touching auth, payments, user data or external input |
| `/plan` | Plan mode for a quick task that doesn't need a spec |

The kit avoids these names on purpose: a project skill with the same name would hide the built-in command (or, for `/ship`, never load).

Examples that work well:

```
/do Let users reset their password by email. The link expires after 30 minutes and works once.
Only for accounts with a verified email. Use the existing mailer in src/lib/mail.

/do Checkout total is wrong when a coupon and a gift card are combined.
Reproduce: cart of 2 items, coupon SAVE10, gift card 5.00. Expected 13.00, got 8.00.

/do Can our Postgres 15 setup handle full-text search on 2M product rows under 100 ms?

/do Split src/billing/invoice.ts (900 lines) into calculation, formatting and persistence, no behavior change.

/do Audit the backend for dead code and slow queries.

/do Why does the nightly export sometimes take 3 hours?

/do How does a webhook get from the API to the worker?

/learn You added a new date helper instead of using src/lib/dates.ts. Always reuse it.
```

Tips:
- **One task per session.** `/clear` between unrelated tasks.
- **Ask for evidence, not adjectives:** the commands it ran and their output.
- **Stop drift early.** `Esc` the moment Claude drifts; `/rewind` rolls back code and conversation.
- **When Claude needs you,** it asks with multiple-choice questions. Where that isn't possible (an unattended run), it asks in plain words what it needs and stops.

---

## What keeps the quality up

No single layer is enough; together they cover each other's gaps.

| Layer | What it does | Built from |
| --- | --- | --- |
| **Instructions** | `AGENTS.md` (how to work, definition of done), area rules in `.claude/rules/` loaded by path, and the 32-section standard | Claude Code memory and skills |
| **Approved plans** | `/spec` runs in plan mode, where edits aren't possible; you approve the plan before the spec exists | Plan mode |
| **Your project's tools** | Typecheck, linter with anti-slop rules (no debug output, no TODOs, no skipped tests, no blanket suppressions, complexity limits), tests with changed-line coverage, secrets scan, dependency audit, architecture rules | Your toolchain, set up and verified by `/setup-quality` |
| **Independent review** | Read-only reviewers who didn't write the code: `/critique` and `/spec-review` against your spec and standard; Claude Code's `/code-review`, `/simplify` and `/security-review`; the Claude PR review in CI | Subagents, built-in commands, GitHub Actions |
| **The finish check** | When Claude says it's done, an agent reads the session transcript: the checks must actually have run after the last edit and passed, no test weakened, no placeholders, and any spec marked approved must follow your approval. Otherwise Claude goes back to work with the reason. Questions to you, "I'm blocked, I need…" and plain answers pass at once without reading anything. When unsure it lets Claude stop, so it can't trap it in a loop | An agent-based Stop hook (experimental Claude Code feature; no script) |
| **Permissions** | Secrets can't be read or edited; Claude can't edit its own settings, skills or agents; force pushes and `--no-verify` are denied; pushes, resets, `rm -rf`, publishing and deploys ask you | `.claude/settings.json` |
| **Sandbox** (optional) | Shell commands can't write outside the project or into Claude Code's settings, enforced by the operating system | Claude Code's sandbox |
| **CI and branch protection** | The same Full checks on every PR; merges need a green run and your approval | GitHub |
| **You** | Approve plans, confirm pushes and deploys, merge | |

The finish check is a judgement made by a model, so it isn't a hard gate. The hard gates are the ones that don't depend on Claude at all: permission rules, the sandbox, CI and branch protection.

---

## The session tracker

The kit's only script, `.claude/hooks/track-changes.sh`. It judges nothing and blocks nothing: it records where each session started, so anyone can see exactly what the session changed.

| Command | Shows |
| --- | --- |
| `track-changes.sh files` | Files changed this session: committed or not, and new files. Your edits from before the session and files you had lying around untracked are left out |
| `track-changes.sh diff` | The session's changes as one diff |
| `track-changes.sh branch` | The whole branch as its pull request will show it |
| `track-changes.sh size` | Lines changed in that pull request, lock and minified files not counted (for the PR size limit) |

It runs as a `SessionStart` hook. A resumed, cleared or compacted session keeps its original starting point, and switching or creating branches during the session doesn't lose anything. Snapshots live in `.claude/.state/sessions/` and under `refs/claude/sessions/`, so git keeps them; the 30 most recent are kept. Each session asks for its own changes by session ID, so two sessions in the same folder don't mix them up. The diffs leave out lock, minified and source-map files, with a note naming the ones that changed, so a dependency bump can't bury the real change. `/spec-review`, `/do`, `/feature` and the status line use it.

The status line (opt-in) is the other small script: one line with the branch, files changed this session, the spec and its status, and the next command to type.

---

## Agents

Both agents are read-only (`Read, Grep, Glob`), load the full standard, skip style, and are told never to invent issues. Claude can't edit their definitions.

| Agent | Job | Output |
| --- | --- | --- |
| `plan-critic` | Checks a draft spec against the code: what to cut, simpler designs, untestable criteria, broken callers, missing non-functional answers, PRs to split, spikes needed | `Verdict: ready` or `needs changes`, plus findings citing S-sections |
| `reviewer` | Checks the whole PR against the spec and every applicable section of the standard. Treats weakened linters, tests or CI as blockers | `[blocker\|major\|minor] S<id> file:line: problem → fix`, plus the sections checked |

Each has **project memory** (`.claude/agent-memory/<agent>/MEMORY.md`, committed with the code): after a review it notes patterns worth remembering about this codebase, such as a mistake made here before or a false alarm to avoid, and reads them at the start of the next. Memory gives an agent Write and Edit; their instructions limit those to their own memory file, and anything else they wrote would show up in the reviewed diff.

To reduce shared blind spots, set `model:` in the reviewer to a different model than the one writing code.

---

## Claude Code features the kit uses

| Feature | What the kit uses it for |
| --- | --- |
| **Plan mode** (`EnterPlanMode`, `ExitPlanMode`) | `/spec` researches without being able to edit, and you approve the plan with the built-in prompt |
| **Interactive questions** (`AskUserQuestion`) | Clarifying requests, choosing a workflow, approving setup and refactor plans, opening PRs, deploys and rollbacks |
| **Skills** with argument hints and dynamic context (`` !`cmd` ``) | `/do` loads the branch, spec, setup and PR state before reading your request; `/spec-review` and `/critique` load the spec and diff themselves |
| **Skills that run in a subagent** (`context: fork`, `background: false`) | `/spec-review` and `/critique` run their agent and wait, so the build can act on the findings in the same turn |
| **Subagents** and **Explore** subagents | Read-only reviewers; parallel research during planning |
| **Subagent memory** (`memory: project`) | Reviewers remember this codebase's recurring problems |
| **Agent hooks** (experimental) | The finish check, which verifies claims against the transcript, with no script |
| **Hooks** (`SessionStart`) | The session tracker |
| **Permissions** and the **sandbox** | Protected files and commands; OS-level limits on shell writes |
| **Built-in commands** | `/ship`, `/code-review`, `/simplify`, `/security-review` instead of kit copies |
| **Background sessions** (`claude --bg`), **worktrees**, **cross-session messaging** | Independent work in parallel, with a notice when it finishes |
| **`/goal`** | Let an approved spec run to completion in this session |
| **Status line** | Where you are and what to type next |
| **Effort levels** | `/spec` at `xhigh`, the reviewers at `high` |

**Not switched on: agent teams.** They're experimental (`CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1`) and change how Claude delegates for the whole session. They suit two jobs well:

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
| Start independent work without leaving this session | `/do fix the flaky date test in the background`. Claude confirms, then runs `claude --bg --worktree <name> --name <name> "/bugfix …"` and asks to be told when it finishes |
| Watch, answer or stop background sessions | `claude agents` (or `claude attach <name>`, `claude logs <name>`) |
| Build the approved spec while you do something else | `/bg build it` sends this session to the background |
| Let it keep going until done, here | `/goal every acceptance criterion in specs/<name>.md has a passing test and the Full checks pass` |
| Run it unattended from a terminal | `claude -p "/goal every acceptance criterion in specs/<name>.md has a passing test and the Full checks pass"` |
| Try something without derailing the current work | `/subtask <task>` forks the conversation; `/btw <question>` asks a side question |
| Copy this conversation into a second session | `/fork <what the copy should do>` |

A background session starts from the base branch, so commit the kit there first (merge the setup PR). Sessions don't edit each other's worktrees; they message each other instead. `.claude/worktrees/` is git-ignored.

---

## The engineering standard (S1–S32)

The full standard ships as the `engineering-standards` skill. The plan-critic and reviewer load it in full, and every finding cites the section it breaks.

| Group | Sections |
| --- | --- |
| How to work | S1 Understand before acting · S2 Plan before coding · S3 Scope discipline · S4 Follow the project |
| Code quality | S5 Readability · S6 Design principles (SOLID, DRY, KISS, YAGNI, Demeter, the laws of Hyrum, Gall, Conway, Kernighan) · S7 Architecture and domain modeling · S8 Code smells · S9 AI-specific slop · S10 Types and contracts · S11 Functional habits · S12 Error handling |
| Testing | S13 Testing: pyramid, test-first, behavior over implementation, flaky tests, test data, coverage as a signal, mutation, contract and property-based tests, no test gaming |
| Security and data | S14 Security (OWASP, no home-made crypto, fuzzing, threat modeling) · S15 Data and database · S16 Privacy, legal and compliance |
| Systems | S17 Performance · S18 Concurrency and distributed systems · S19 API design · S20 Observability · S21 Reliability and operations (blast radius, restore drills) · S22 Configuration · S23 Dependencies and supply chain · S24 Frontend |
| Change management | S25 Git and pull requests (short-lived branches) · S26 Documentation (semantic versioning) · S27 Refactoring and legacy code · S28 Team and delivery health (DORA) |
| Agent discipline | S29 No hallucination · S30 Completeness · S31 Tools, long tasks and verification · S32 Safety and cost |

Plus the ISO/IEC 25010 quality attributes and an expert mindset. Design and simplicity can only be judged, never fully automated: that's why reviewers judge them and plan approval and the merge stay with you.

---

## What init installs

| Path | Purpose | Owned by |
| --- | --- | --- |
| `AGENTS.md` | Project facts, the Commands, how to work, definition of done; merged into yours. Read by Claude Code and other coding agents | You |
| `CLAUDE.md` | Only if you already have one: the installer adds an `@AGENTS.md` import to it, because Claude Code reads `AGENTS.md` by itself only when there's no `CLAUDE.md` | You |
| `.claude/settings.json` | Permission rules, the session tracker and the finish check; merged into yours | You |
| `.claude/settings.local.json` | Status line and sandbox, if you chose them (personal, not committed) | You |
| `.claude/rules/*.md` | Area rules loaded per path (API, frontend, database, testing, security) | You |
| `.claude/hooks/` | `track-changes.sh`, `statusline.sh` | Kit |
| `.claude/agents/` | `plan-critic.md`, `reviewer.md` | Kit |
| `.claude/skills/` | All the commands, plus `engineering-standards` and `setup-quality` | Kit |
| `.claude/kit-manifest.txt` | The kit's files, so upgrades can remove ones a new version drops | Kit |
| `.claude/agent-memory/` | What the reviewers learned (created as they work; commit it) | Agents |
| `specs/TEMPLATE.md`, `docs/adr/TEMPLATE.md` | Spec and decision record templates | You |
| `.github/workflows/` | `quality.yml` (filled by `/setup-quality`); `claude.yml` and `claude-review.yml` only if you asked for Claude on GitHub (they need the `ANTHROPIC_API_KEY` secret or the Claude GitHub app) | You |

---

## Upgrading

```bash
claude plugin update expert-workflow@anti-slop
```

Then run `/expert-workflow:init` in each project. It replaces only the kit's own files and keeps everything your team changed. If your project already has a skill with the same name as a new kit workflow (your own `/test`, say), yours is kept and the installer lists it; rename yours to use the kit's.

**From version 1** (the one with guard scripts), the upgrade also:
- removes the old scripts (`scripts/*.sh`, the guard hooks and `lib.sh`) and their hook entries and permission rules from `settings.json`;
- renames a `CLAUDE.md` that an earlier kit version created to `AGENTS.md`;
- moves the commands from `.claude/quality.conf` into the Commands section of `AGENTS.md`, then deletes it;
- removes the old kit `/plan`, `/review`, `/ship` and `/deep-review` (a skill of your own with one of those names is kept);
- offers to replace the old lines in your "How to work here" section.

Without the plugin, from a clone of this repository: `./install.sh /path/to/project [--upgrade] [--statusline] [--sandbox]`. Running it twice changes nothing.

---

## Troubleshooting

| Problem | Fix |
| --- | --- |
| The tracker or finish check doesn't run | Install `jq`; accept the workspace trust dialog; restart Claude Code; check `/hooks` |
| "No session snapshot yet" | The tracker starts with a session: restart Claude Code in the project |
| The finish check keeps sending Claude back | Read its reason. Usually the checks weren't run or failed; if the work is truly blocked, Claude should stop and say plainly what it needs from you |
| The finish check let something through | It's a model's judgement, not a gate: `/spec-review`, CI and branch protection are the hard stops |
| The finish check makes every reply slower | It answers plain replies and questions at once, without reading the transcript; only "done" claims are verified, which takes a little longer. If the team decides it isn't worth it, remove the `Stop` entry from `.claude/settings.json` |
| Claude's GitHub review fails | Add the `ANTHROPIC_API_KEY` repository secret (Settings → Secrets and variables → Actions), or run `/install-github-app` in Claude Code |
| A question from Claude never closes | Questions wait for your answer. Set `askUserQuestionTimeout` (for example `5m`) in `/config` to let Claude carry on |
| Too many permission prompts | Run `/fewer-permission-prompts`, or allow your test commands in `.claude/settings.local.json` |
| The sandbox blocks a command that needs the network | Approve it when asked, or adjust the sandbox settings with `/sandbox` |
| Claude doesn't seem to know the project's instructions | Claude Code reads `AGENTS.md` when the project has no `CLAUDE.md`. If there is one, move its content into `AGENTS.md` and delete it, or keep the `@AGENTS.md` line the installer added to it |
| Claude ignores a rule | Check `/context`; shorten `AGENTS.md`; turn a no-exceptions rule into a permission rule or a linter rule |
| Marketplace add fails on a private repo | `export CLAUDE_CODE_PLUGIN_PREFER_HTTPS=1` and make sure your git login can read the repo |

---

## Known limits

- **The finish check and the reviewers are models.** They catch a lot, not everything. The hard gates are permission rules, the sandbox, CI and branch protection, and you.
- **Without the sandbox, shell commands aren't restricted beyond the permission rules.** Turn it on where your platform supports it.
- **Branch protection is on GitHub, not in the kit.** Until you enable it, nothing stops a merge to `main` except your confirmation of pushes.
- **Newer Claude Code features.** Plan mode approval, the subagent skills, memory, background sessions and the agent hook (marked experimental by Claude Code) were written from the documentation; the kit's tests cover the two scripts and the installer, not a live session. Report anything that misbehaves.
- **Other coding agents get instructions, not enforcement.** `AGENTS.md` tells them to write a spec and wait for approval, run the checks and review their own diff against the standard, but the commands, reviewers and finish check are Claude Code's. CI and branch protection cover everyone.
- **Some things stay human.** Keep human review for anything high-risk: auth, payments, data migrations, infrastructure.

---

## Developing this plugin

```
.claude-plugin/plugin.json        # plugin manifest
.claude-plugin/marketplace.json   # marketplace "anti-slop", source "./"
skills/init/SKILL.md              # /expert-workflow:init
install.sh                        # copies and merges the kit into a project
kit/                              # everything that lands in a project
tests/run.sh                      # tests for the two scripts and the installer
```

Before a release:

```bash
tests/run.sh                                                          # all must pass
shellcheck -S warning install.sh tests/run.sh kit/.claude/hooks/*.sh
claude plugin validate --strict .
```

CI runs the tests on Ubuntu and on macOS with its own bash 3.2.

---

## License

MIT. See [LICENSE](LICENSE).
