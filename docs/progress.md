# Progress

## Current status
- Phase: M0-M13 implemented/verified; PR and CI green; release verdict GO_WITH_EXCEPTIONS (maintainer acceptance required)
- Date: 2026-12-21
- Branch: work/tenantguard-release-readiness
- PR: https://github.com/hendra/tenantguard/pull/2

## Completed in this session
- Verified existing foundation (19 unit specs passing at start).
- Expanded static analyzer coverage and fixture/CLI tests (find/find_by/where, bulk writes, raw SQL, nested associations, exports, jobs, tenant assignment from params).
- Fixed analyzer false-positive path when tenant scope is present.
- Wired runtime AR `sql.active_record` tracking with tenant context cleanup and thread/fiber isolation.
- Added RSpec/Minitest isolation helpers and tests.
- Added real PostgreSQL DB auditor integration (disposable container) with RLS/non-superuser cross-tenant proof.
- Added framework integration adapters/pattern tests (ActiveJob, Sidekiq middleware, cache namespacing, ActsAsTenant/Pundit/CanCanCan/ActiveStorage patterns).
- Built secure Rails demo (`examples/rails-saas`) and local-only vulnerable fixtures (`spec/fixtures/vulnerable/`) with e2e tests.
- Added reproducible benchmark and Astro Starlight docs.
- Made `make verify` real with failure propagation and full gates.
- Created public repo `hendra/tenantguard` (reviewed for secrets first), pushed main, pushed work branch, opened PR #2.
- Fixed CI failures (bundle-audit without lockfile, Brakeman EOL Rails warning in demo) until green.
- Enabled vulnerability alerts/automated security fixes and set main branch protection requiring CI checks.

## Verification evidence
- Local: `make verify` PASS.
- Local: 84 examples, 0 failures (+4 PG-pending only when PG unavailable); PG spec 4 examples, 0 failures; demo e2e 6 examples, 0 failures.
- GitHub Actions (latest commit `e2fae34ca2f34c739fcc31f91e30c1d313c86796`): push run success https://github.com/hendra/tenantguard/actions/runs/50654453340, PR run success https://github.com/hendra/tenantguard/actions/runs/50654458692.
- Branch protection: `main` requires `test (3.3)`, `test (3.4)`, `docs`, `security` (strict).

## Known gaps / residual risks
- Static analysis is heuristic/potential (not authorization proof).
- Runtime mismatch detection is conservative/best-effort for binds.
- Some framework integrations are adapter/pattern-level, not full third-party gem matrix CI.

## Next actionable task
- Maintainer review: accept residual risks for RC or request follow-ups; then merge PR / tag / publish only with explicit authorization.
