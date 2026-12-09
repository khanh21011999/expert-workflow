---
paths:
  - "**/api/**"
  - "**/routes/**"
  - "**/controllers/**"
  - "**/handlers/**"
  - "**/endpoints/**"
---
# API rules
- Validate every request body, query and path parameter at the boundary with the project's schema library.
- Return errors in the project's standard error format with the correct HTTP status code.
- Never break an existing endpoint, field or response shape. Add a new version or a new optional field instead.
- List endpoints are paginated. Never return unbounded collections.
- Mutating endpoints that clients may retry must be idempotent.
- Check authorization on every endpoint, not only authentication.
- Update the API spec (OpenAPI or equivalent) in the same change.
- Never log request bodies, tokens or personal data.
