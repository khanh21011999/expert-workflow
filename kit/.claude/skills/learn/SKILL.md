---
name: learn
description: Turn a mistake or correction from this session into a permanent rule.
argument-hint: "<what went wrong and what to do instead>"
disable-model-invocation: true
---
Turn this correction into a permanent rule: $ARGUMENTS

1. Name the mistake in one sentence and why it happened (missing information, unclear rule, or a rule that was ignored).

2. Choose where the fix belongs:
   - Claude couldn't know something about this project → one line in CLAUDE.md (Conventions or Gotchas).
   - The rule matters only for certain files → one line in the matching .claude/rules/*.md file, or a new rule file with a paths: filter.
   - It must never happen, with no exceptions → propose a hook change or a permission deny rule instead of a written rule.
   - It's a repeated multi-step procedure → propose a new skill.

3. Write the rule
   - One line, plain words, specific (name the file, helper or command). No capital-letter emphasis.
   - Check it doesn't duplicate or contradict an existing line; update the existing line instead if one is close.
   - Keep CLAUDE.md under 200 lines. If it's close, suggest what to move into .claude/rules/.

4. Show me the exact edit and where it goes. Apply it only after I approve.
