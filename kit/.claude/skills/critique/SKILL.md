---
name: critique
description: Attack a spec with the read-only plan-critic subagent before it is approved. Pass the draft as the argument (as /spec does), or a spec path; with no argument it critiques the active spec. Use before asking for plan approval, and after big spec changes.
argument-hint: "[the draft spec, or specs/<name>.md]"
context: fork
agent: plan-critic
background: false
---
Critique a spec against this codebase. The spec to critique, when one is given here (usually a draft from /spec that isn't saved yet), or a path to read:

$ARGUMENTS

If nothing is given above, critique the active spec below.

## The active spec

```!
s=$(cat .claude/.state/active-spec 2>/dev/null)
if [ -n "$s" ] && [ -f "$s" ]; then echo "Path: $s"; echo; cat "$s"; else echo "No active spec is set. Read the spec path given above."; fi
```

## Project context

```!
sed -n '1,80p' CLAUDE.md 2>/dev/null || true
```
