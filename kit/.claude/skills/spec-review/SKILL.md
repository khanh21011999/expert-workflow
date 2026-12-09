---
name: spec-review
description: Independent senior review of the whole pull request by the read-only reviewer subagent, with the active spec and the full diff loaded automatically. Use after implementing and before shipping, and after every round of fixes.
argument-hint: "[focus, e.g. security]"
context: fork
agent: reviewer
background: false
---
Review the change below. Requested focus: $ARGUMENTS
If a focus is given (for example "security"), review only the standard sections for it (security means S14 and S16) and trace every external input to where it is used. Otherwise review everything, in your usual order.

## The spec (the contract)

```!
s=$(cat .claude/.state/active-spec 2>/dev/null)
if [ -n "$s" ] && [ -f "$s" ]; then echo "Path: $s"; echo; cat "$s"; else echo "No active spec. Review against the intent stated in the commit messages and the engineering standard."; fi
```

## Commits on this branch

```!
b=$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null || echo main)
git log --format='%h %s%n%b' "$(git merge-base HEAD "$b" 2>/dev/null || echo HEAD)..HEAD" 2>/dev/null | head -n 200 || true
```

## Files changed in this session

```!
CLAUDE_TRACK_SESSION="${CLAUDE_SESSION_ID}" .claude/hooks/track-changes.sh files 2>&1 || true
```

## The whole pull request

```!
CLAUDE_TRACK_SESSION="${CLAUDE_SESSION_ID}" .claude/hooks/track-changes.sh branch 2>&1 || true
```

If the pull request section above is empty or shows an error, report that as a blocker: you cannot review what you cannot see. Pay most attention to the files changed in this session, but review the whole pull request.
