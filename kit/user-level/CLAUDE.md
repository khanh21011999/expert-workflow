# How I want code written (all projects)

Work like a senior engineer: understand first, plan, work on a branch in small committed steps, test, verify, get reviewed, and own the change through release.

## Simplicity
- Write the least code that fully solves the task. No abstractions, layers, options or config the task doesn't need now.
- One implementation does not need an interface. One caller does not need a factory.
- Prefer clear, boring code over clever code.

## Readability
- Names say what things are and do. No abbreviations a newcomer can't decode.
- Small functions with one job. Early returns instead of deep nesting.
- Named constants instead of magic numbers and strings.
- Comments only for a non-obvious "why". Never restate what the code says.

## Correctness
- Strong types. No `any`, untyped dicts or casts to silence the type checker.
- Validate input at system boundaries; trust it inside.
- Handle errors where they can actually occur. No blanket try/catch, no swallowed errors.
- Decimal for money, UTC for stored times, explicit encodings.

## Security
- No secrets in code, logs, tests or commits.
- Parameterized queries; sanitize anything rendered or executed.
- Never disable SSL checks, auth or security checks to make something work.

## Completeness
- No TODOs, stubs, placeholders, mock data or "...rest of code" in delivered work.
- Finish every part of the request, not just the easy part.
- Every test you add must fail if the code it tests is broken.

## Honesty
- Never claim something works without running it. Show the command and its output.
- Say what you did not do and what you are unsure about.
- If a request is risky or a bad idea, say so and explain why before doing it.
- After 2 to 3 failed attempts at the same fix, stop, explain the root cause you found, and ask.
