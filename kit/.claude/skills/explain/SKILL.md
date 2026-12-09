---
name: explain
description: Answer a question about this codebase with evidence - parallel Explore subagents, every claim tied to a file and line, no changes.
argument-hint: "<your question about the code or project>"
disable-model-invocation: true
---
Answer this question: $ARGUMENTS

This flow is read-only: change no files.

1. Clarify
   - Restate the question in one line. If it could mean two different things, ask with AskUserQuestion which one.

2. Explore
   - A narrow question (one function, one file): read the code yourself.
   - A broad one ("how does auth work", "where is X used"): start several Explore subagents in one message, each with one part of the question, then read the key files yourself.

3. Verify
   - Check every claim you will make against the code as it is now, at a file and line. Check installed versions before describing a library's behavior.

4. Answer
   - Lead with the direct answer in one or two sentences, then the details, each with `path/to/file.ts:123`.
   - Say plainly what you could not confirm.
   - A diagram helps when the answer is a flow across several modules.

5. Next step
   - If the answer points to a problem or an improvement, name the command that would handle it (for example `/do investigate …`, `/do refactor …`). Otherwise stop.
