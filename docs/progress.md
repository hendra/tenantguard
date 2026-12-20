# Progress

## Current status
- Phase: M0-M11 implemented and locally verified; M12/M13 in progress (GitHub PR/CI/release prep)
- Date: 2026-12-20
- Branch: work/tenantguard-release-readiness

## Completed in this session
- Verified existing foundation (19 unit specs passing at start).
- Expanded static analyzer coverage and fixtures for find/find_by/where, bulk writes, raw SQL, nested associations/joins, exports, jobs, and tenant assignment from params.
- Added CLI tests for format (text/json/html/sarif), baseline, exclusion, fail-on, severity filter, exit codes, and report command.
- Fixed analyzer to avoid false positives when tenant scope is present in arguments/receiver chain.
- Wired runtime query tracker to ActiveRecord `sql.active_record` notifications and added real SQLite/ActiveRecord integration tests.
- Hardened tenant context cleanup and isolation (thread + fiber) and added tests.
- Added Rack middleware cleanup tests.
- Added RSpec/Minitest isolation helpers and tests.
- Added real PostgreSQL DB auditor integration tests (disposable container) covering missing column/nullability/index/FK, RLS enabled/no-policy/not-forced, and non-superuser cross-tenant RLS isolation proof.
- Added framework integration adapters/patterns: ActiveJob context propagation, Sidekiq server/client middleware, cache key namespacing, ActsAsTenant/Pundit/CanCanCan/ActiveStorage pattern tests.
- Built real secure Rails SaaS demo (`examples/rails-saas`) with safe controller patterns and local-only intentionally vulnerable test fixtures (`spec/fixtures/vulnerable/`).
- Added demo e2e tests (safe isolation + vulnerable fixture detection).
- Added reproducible benchmark (`benchmark/static_scan_benchmark.rb`).
- Added Astro Starlight docs site (`apps/docs`) and threat model/security docs.
- Made `make verify` real (lint, unit, real PG integration, isolation, demo e2e, security scans, benchmarks, gem build, isolated install + clean Rails app smoke, docs build) with failure propagation.
- Updated CI workflow for Ruby matrix + Postgres + docs + security scans.

## Verification evidence
- `BUNDLE_PATH=vendor/bundle bundle exec rspec spec/unit spec/integration --format progress` => 84 examples, 0 failures, 4 pending (PG specs pending only when PG unavailable).
- `TENANTGUARD_PGPORT=32768 BUNDLE_PATH=vendor/bundle bundle exec rspec spec/integration/db_auditor_postgres_spec.rb --format progress` => 4 examples, 0 failures.
- `bash scripts/verify.sh e2e` => 6 examples, 0 failures.
- `make verify` => PASS (includes real PG integration, isolation, demo e2e, security scans, benchmark, gem build, isolated gem install + clean Rails app smoke, docs build).
- `gem build tenantguard.gemspec` => `tenantguard-0.1.0.rc1.gem`.

## Known gaps / not complete
- GitHub PR not created/updated yet for `work/tenantguard-release-readiness`.
- GitHub Actions CI not yet run/verified on pushed commit.
- Required GitHub security settings / required checks not yet fully configured/verified.
- Sidekiq/ActsAsTenant/Pundit/CanCanCan/ActiveStorage are covered by adapters/pattern tests, not by full installed-gem matrix runs.
- Release verdict cannot be GO until CI is green and PR/checks are verified.

## Next actionable task
1. Commit intended changes on `work/tenantguard-release-readiness`.
2. Push branch to `origin` and create/update PR to `main`.
3. Configure available GitHub security settings and required checks.
4. Watch CI for the latest commit, fix failures, and re-run until green.
5. Update `docs/release-status.json` and `docs/release-readiness-report.md` with final GO/NO-GO verdict and evidence.
