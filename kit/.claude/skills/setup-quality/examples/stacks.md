# Typical quality commands by stack

Starting points only. /setup-quality must check each command works in the actual repository and prefer the tools the project already uses. The Checks and Full checks lines in AGENTS.md chain these (`&&`); the Full checks are what CI runs. For a secrets scan of the whole repository, run gitleaks with `gitleaks dir --no-banner --redact .` (gitleaks 8.19+; older: `gitleaks detect --no-git --source .`).

## TypeScript / JavaScript (pnpm shown; swap for npm, yarn or bun)

| What | Typical command |
| --- | --- |
| Checks | `pnpm tsc --noEmit` · `pnpm eslint . --max-warnings 0` · `pnpm vitest run --changed` |
| Full checks: tests with coverage | `pnpm tsc --noEmit` · `pnpm eslint . --max-warnings 0` · `pnpm vitest run --coverage` |
| Format | `pnpm prettier --write --ignore-unknown .` |
| Architecture | `pnpm depcruise --config .dependency-cruiser.cjs src` (config: dependency-cruiser.cjs) |
| Duplication | `pnpm jscpd --threshold 3 --gitignore src` |
| Secrets | `gitleaks dir --no-banner --redact .` |
| Dependency audit | `pnpm audit --audit-level high` |
| Changed-line coverage | `diff-cover coverage/lcov.info --compare-branch=origin/main --fail-under=80` |
| Mutation (weekly CI) | `pnpm stryker run` |
| Lint rules | eslint.anti-slop.mjs |

## Python

| What | Typical command |
| --- | --- |
| Checks | `ruff check .` · `ruff format --check .` · `mypy src` · `pytest -q -x` |
| Full checks: tests with coverage | same, with `pytest --cov=src --cov-report=xml` |
| Format | `ruff format .` |
| Architecture | `lint-imports` (config: importlinter.ini) |
| Duplication | `jscpd --threshold 3 --format python src` or `pylint --disable=all --enable=duplicate-code src` |
| Secrets | same loop as TypeScript |
| Dependency audit | `pip-audit` |
| Changed-line coverage | `diff-cover coverage.xml --compare-branch=origin/main --fail-under=80` |
| Mutation (weekly CI) | `mutmut run` |
| Lint rules | ruff.anti-slop.toml |

## Go

| What | Typical command |
| --- | --- |
| Checks | `go vet ./...` · `golangci-lint run` · `go test ./...` |
| Full checks: tests with coverage | `go vet ./...` · `golangci-lint run` · `go test -coverprofile=coverage.out ./...` |
| Format | `gofmt -w .` |
| Architecture | depguard rules in golangci-lint, or `go-arch-lint check` |
| Duplication | covered by the `dupl` linter in golangci-lint |
| Secrets | same loop as TypeScript |
| Dependency audit | `govulncheck ./...` |
| Changed-line coverage | convert coverage.out to Cobertura (gocover-cobertura), then diff-cover |
| Lint rules | golangci.anti-slop.yml |

## Java / Kotlin (Gradle)

| What | Typical command |
| --- | --- |
| Checks | `./gradlew check -x test` · `./gradlew test` |
| Format | `./gradlew spotlessApply`  |
| Architecture | ArchUnit tests, run by `./gradlew test` |
| Duplication | PMD CPD: `./gradlew cpdCheck` |
| Dependency audit | OWASP dependency-check: `./gradlew dependencyCheckAnalyze` |
| Changed-line coverage | JaCoCo XML report + diff-cover |
| Mutation (weekly CI) | PIT: `./gradlew pitest` |

## Rust

| What | Typical command |
| --- | --- |
| Checks | `cargo clippy --all-targets -- -D warnings` · `cargo test` |
| Format | `cargo fmt` |
| Dependency audit | `cargo audit` |
| Changed-line coverage | `cargo llvm-cov --lcov --output-path lcov.info` + diff-cover |
| Mutation (weekly CI) | `cargo mutants` |
