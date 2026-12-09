---
name: investigate
description: Find the root cause of a problem - reproduce it, form hypotheses, gather evidence (logs, profiles, git history) until one cause holds, then hand off the fix.
argument-hint: "<the symptom: what happens, where, since when, how often>"
disable-model-invocation: true
---
Investigate: $ARGUMENTS

This flow finds the cause; it does not fix it. Change no code except temporary diagnostics, which you remove before you finish.

1. Symptom and scope
   - Restate the symptom: what happens, what should happen, where, since when, how often. Ask with AskUserQuestion for anything essential that's missing (logs, an example request, the environment).

2. Reproduce
   - Find the smallest reliable way to reproduce it: a test, a script, a request. If it only happens in production, say what evidence you need instead.

3. Hypotheses
   - List the plausible causes, most likely first, each with what evidence would confirm or rule it out.

4. Evidence
   - Test each hypothesis in order: logs, a profiler or timing, a debugger or narrow test, `git log -p` and `git blame` on the code involved, `git bisect` when it used to work. Use parallel Explore subagents for wide searches.
   - Keep a short record: hypothesis → evidence → confirmed or ruled out.

5. Root cause
   - Stop when one cause explains every observation. State it in two or three sentences, with the evidence and file:line.
   - If nothing holds after the likely hypotheses, stop: report what is ruled out and ask me for what you need next.

6. Note and hand off
   - Remove temporary diagnostics. Save the investigation in docs/investigations/<YYYY-MM-DD>-<short-name>.md (symptom, hypotheses, evidence, root cause) if it took real digging.
   - Name the next step: `/do fix …` (bugfix), `/do make … faster` (optimize), `/do hotfix …` if production is affected now, or `/do spec …` if the fix needs a design change.
