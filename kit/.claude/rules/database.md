---
paths:
  - "**/migrations/**"
  - "**/models/**"
  - "**/repositories/**"
  - "**/*.sql"
  - "**/schema*"
  - "**/prisma/**"
---
# Database rules
- Every schema change is a new migration. Never edit a migration that has already run.
- Migrations are reversible, or the change explains why they cannot be.
- Add constraints (NOT NULL, foreign keys, unique) that match the business rules.
- Add an index for every new query filter or join column on a large table.
- No N+1 queries: load related data in one query or a batch.
- Use transactions when several writes must succeed or fail together.
- Parameterized queries only. Never build SQL with string concatenation.
- Money is a decimal type; timestamps are stored in UTC.
