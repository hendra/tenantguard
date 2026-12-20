# Progress

## Current status
- Phase: foundation implemented (M0/M1/M2/M7/M8 partial), verification in progress
- Date: 2026-12-20

## Completed in this session
- Created gem structure (`lib/`, `exe/`, `spec/`, `docs/`, `.github/`, `examples/`, `apps/`, `benchmark/`, `scripts/`).
- Added gem metadata and build files (`tenantguard.gemspec`, `Gemfile`, `Rakefile`, `Makefile`, `.gitignore`, `LICENSE`).
- Added core docs: `README.md`, `CHANGELOG.md`, `SECURITY.md`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `AGENTS.md`.
- Implemented configuration API (`TenantGuard.configure`, validation, defaults).
- Implemented thread-local tenant context with nested push/pop and exception-safe cleanup.
- Implemented Prism AST static analyzer (TG001-TG010) with findings, severity/confidence/classification, evidence, remediation.
- Implemented result model with dedupe/fingerprint and baseline filtering.
- Implemented reporters: terminal, JSON (schema v1.0.0), HTML (escaped), SARIF (2.1.0).
- Implemented CLI: version, rules, doctor, init, audit, verify (static), baseline, report, generate-tests, audit-db.
- Implemented runtime query tracker skeleton (opt-in, disabled/report/strict modes) and Rack middleware.
- Implemented PostgreSQL DB auditor skeleton (read-only checks for tenant column/nullability/index/FK/RLS).
- Added Rails install generator template.
- Added CI workflow skeleton, Dependabot config, PR/issue templates.

## Verification evidence
- `BUNDLE_PATH=vendor/bundle bundle install` completed (local run).
- `BUNDLE_PATH=vendor/bundle bundle exec rspec spec/unit --format documentation` passed: 19 examples, 0 failures.
- `BUNDLE_PATH=vendor/bundle make lint` passed.
- `gem build tenantguard.gemspec` succeeded (`tenantguard-0.1.0.rc1.gem`).
- Manual smoke: `bundle exec exe/tenantguard version` and `bundle exec exe/tenantguard rules` produced expected output.

## Known gaps / not complete
- M0-M13 are not fully implemented or fully verified.
- Static analyzer rules need broader coverage and false-positive/false-negative fixtures.
- Runtime instrumentation not integrated with Rails/ActiveRecord notifications end-to-end.
- DB auditor not tested against real PostgreSQL.
- No Rails demo app, no acceptance tests, no benchmarks, no full security/tooling audit.
- No GitHub repo/remote/CI run verification.
- Gem install into clean Rails app not verified.

## Next actionable task
1. Add static analyzer fixture specs (safe/unsafe cases) and improve rule coverage (nested resources, raw SQL cases, bulk ops, exports/jobs).
2. Add unit tests for CLI JSON/SARIF output, severity filtering (`--fail-on`/`--severity`), and baseline/report commands.
3. Implement real runtime ActiveRecord notification subscription tests (with SQLite/AR test harness) and context leak detection.
4. Implement Rails integration test harness (dummy app / request specs) for `with_tenant` + middleware.
5. Build PostgreSQL DB auditor integration tests using local PostgreSQL container/service.
6. Continue through M4-M13; update this file and `docs/release-status.json` after each verified milestone.
