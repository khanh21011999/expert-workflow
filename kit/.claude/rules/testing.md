---
paths:
  - "**/*.test.*"
  - "**/*.spec.*"
  - "**/test_*.py"
  - "**/*_test.py"
  - "**/*_test.go"
  - "**/tests/**"
  - "**/__tests__/**"
---
# Testing rules
- Test behavior through the public interface, not implementation details.
- Each test name describes the behavior it checks.
- Cover the main path, edge cases (empty, null, boundary values) and failure paths.
- Arrange, act, assert. One behavior per test.
- Mock only external boundaries (network, clock, third-party services). Don't mock the code under test.
- Tests are deterministic: no real network, no dependence on current time, random values or test order.
- A new test must fail when the code it tests is broken. Check this once by breaking the code.
- Never skip, delete or loosen an existing test to make it pass.
- Every bug fix comes with a regression test that failed before the fix.
