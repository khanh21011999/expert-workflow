---
name: critique
description: Attack the active draft spec with the read-only plan-critic subagent, with the spec loaded automatically. Use at the end of /plan, before asking for approval, and again after big spec changes.
argument-hint: "[specs/<name>.md, if not the active spec]"
context: fork
agent: plan-critic
background: false
---
Critique the spec below against this codebase. If a different spec path was given here, read that file and critique it instead: $ARGUMENTS

## The active spec

```!
s=$(cat .claude/.state/active-spec 2>/dev/null)
if [ -n "$s" ] && [ -f "$s" ]; then echo "Path: $s"; echo; cat "$s"; else echo "No active spec is set. Read the spec path given above."; fi
```

## Project context

```!
sed -n '1,80p' CLAUDE.md 2>/dev/null || true
```
