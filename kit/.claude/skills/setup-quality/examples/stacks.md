# Typical quality.conf values by stack

Starting points only. /setup-quality must check each command works in the actual repository and prefer the tools the project already uses.

## TypeScript / JavaScript (pnpm shown; swap for npm, yarn or bun)

| Field | Typical value |
| --- | --- |
| CHECK_COMMANDS | `pnpm tsc --noEmit` · `pnpm eslint . --max-warnings 0` · `pnpm vitest run --changed` |
| FULL_CHECK_COMMANDS | `pnpm tsc --noEmit` · `pnpm eslint . --max-warnings 0` · `pnpm vitest run --coverage` |
| FORMAT_COMMAND | `pnpm prettier --write --ignore-unknown {file}` |
| ARCHITECTURE_COMMAND | `pnpm depcruise --config .dependency-cruiser.cjs src` (config: dependency-cruiser.cjs) |
| DUPLICATION_COMMAND | `pnpm jscpd --threshold 3 --gitignore src` |
| SECRETS_COMMAND | `for f in {files}; do gitleaks dir --no-banner --redact "$f" || exit 1; done` (gitleaks 8.19+; older: `gitleaks detect --no-git --source "$f"`) |
| AUDIT_COMMAND | `pnpm audit --audit-level high` |
| COVERAGE_COMMAND | `diff-cover coverage/lcov.info --compare-branch=origin/main --fail-under=80` |
| MUTATION_COMMAND | `pnpm stryker run` |
| Lint rules | eslint.anti-slop.mjs |

## Python

| Field | Typical value |
| --- | --- |
| CHECK_COMMANDS | `ruff check .` · `ruff format --check .` · `mypy src` · `pytest -q -x` |
| FULL_CHECK_COMMANDS | same, with `pytest --cov=src --cov-report=xml` |
| FORMAT_COMMAND | `ruff format {file}` |
| ARCHITECTURE_COMMAND | `lint-imports` (config: importlinter.ini) |
| DUPLICATION_COMMAND | `jscpd --threshold 3 --format python src` or `pylint --disable=all --enable=duplicate-code src` |
| SECRETS_COMMAND | same loop as TypeScript |
| AUDIT_COMMAND | `pip-audit` |
| COVERAGE_COMMAND | `diff-cover coverage.xml --compare-branch=origin/main --fail-under=80` |
| MUTATION_COMMAND | `mutmut run` |
| Lint rules | ruff.anti-slop.toml |

## Go

| Field | Typical value |
| --- | --- |
| CHECK_COMMANDS | `go vet ./...` · `golangci-lint run` · `go test ./...` |
| FULL_CHECK_COMMANDS | `go vet ./...` · `golangci-lint run` · `go test -coverprofile=coverage.out ./...` |
| FORMAT_COMMAND | `gofmt -w {file}` |
| ARCHITECTURE_COMMAND | depguard rules in golangci-lint, or `go-arch-lint check` |
| DUPLICATION_COMMAND | covered by the `dupl` linter in golangci-lint |
| SECRETS_COMMAND | same loop as TypeScript |
| AUDIT_COMMAND | `govulncheck ./...` |
| COVERAGE_COMMAND | convert coverage.out to Cobertura (gocover-cobertura), then diff-cover |
| Lint rules | golangci.anti-slop.yml |

## Java / Kotlin (Gradle)

| Field | Typical value |
| --- | --- |
| CHECK_COMMANDS | `./gradlew check -x test` · `./gradlew test` |
| FORMAT_COMMAND | `./gradlew spotlessApply` (whole project; Spotless has no single-file mode) |
| ARCHITECTURE_COMMAND | ArchUnit tests, run by `./gradlew test` |
| DUPLICATION_COMMAND | PMD CPD: `./gradlew cpdCheck` |
| AUDIT_COMMAND | OWASP dependency-check: `./gradlew dependencyCheckAnalyze` |
| COVERAGE_COMMAND | JaCoCo XML report + diff-cover |
| MUTATION_COMMAND | PIT: `./gradlew pitest` |

## Rust

| Field | Typical value |
| --- | --- |
| CHECK_COMMANDS | `cargo clippy --all-targets -- -D warnings` · `cargo test` |
| FORMAT_COMMAND | `rustfmt --edition 2021 {file}` |
| AUDIT_COMMAND | `cargo audit` |
| COVERAGE_COMMAND | `cargo llvm-cov --lcov --output-path lcov.info` + diff-cover |
| MUTATION_COMMAND | `cargo mutants` |
