---
paths:
  - "**/auth/**"
  - "**/security/**"
  - "**/middleware/**"
  - "**/*config*"
  - "**/*settings*"
  - "**/Dockerfile*"
  - "**/*.tf"
---
# Security rules
- Secrets come from environment variables or the secret manager, never from code or committed files.
- Add every new environment variable to .env.example with a safe dummy value.
- Least privilege: request only the permissions, scopes and roles the code needs.
- Never disable TLS verification, CSRF protection, auth checks or CORS restrictions.
- Hash passwords with the project's approved algorithm; never store or log them.
- Rate-limit authentication and other abuse-prone endpoints.
- Containers run as a non-root user with pinned base image versions.
