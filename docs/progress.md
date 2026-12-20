# Progress

## Current status
- Phase: M0-M13 implemented/verified; PR and CI green; release verdict GO_WITH_EXCEPTIONS (maintainer acceptance required)
- Date: 2026-12-21
- Branch: work/tenantguard-release-readiness
- PR: https://github.com/hendra/tenantguard/pull/2

## Completed in this session
- Re-verified actual code/tests against the plan (did not rely on prior report).
- Expanded realistic safe/unsafe Prism fixture coverage for find/where/find_by, bulk writes, raw SQL, nested associations, exports, and jobs (inline cases + fixture files under `spec/fixtures/`).
- Expanded CLI tests for format (text/json/html/sarif), baseline filtering, exclusion, fail-on, exit codes, output file, scan alias, and report command.
- Confirmed runtime ActiveRecord `sql.active_record` wiring/tests (including TenantGuard.subscribe_runtime! cleanup) and tenant context cleanup/concurrent thread+fiber isolation.
- Ran targeted specs: 72 examples, 0 failures (analyzer/CLI/context/middleware/runtime).
- Ran full local gate: `make verify` PASS (lint, unit 92 examples, real PG integration 4 examples, isolation, demo e2e 6 examples, security scans, benchmark, gem build, isolated install + clean Rails smoke, docs build).

## Verification evidence
- Local: `BUNDLE_PATH=vendor/bundle make verify` PASS on 2026-12-21.
- Unit: 92 examples, 0 failures.
- Integration (real PostgreSQL, disposable container, RLS/non-superuser/cross-tenant proof): 4 examples, 0 failures (via verify gate).
- Demo e2e (secure Rails SaaS + local-only vulnerable fixtures scan): 6 examples, 0 failures.
- GitHub Actions (latest recorded green commit before this follow-up): `e2fae34ca2f34c739fcc31f91e30c1d313c86796` success (push 50654453340, PR 50654458692).
- Branch protection: `main` requires `test (3.3)`, `test (3.4)`, `docs`, `security` (strict).

## Known gaps / residual risks
- Static analysis is heuristic/potential (not authorization proof).
- Runtime cross-tenant SQL mismatch detection is conservative and bind-inspection is best-effort.
- Some framework integrations are adapter/pattern-level, not full third-party gem matrix CI.

## Next actionable task
- Commit/push this verified test/fixture expansion, confirm PR checks green for the new commit, then maintainer review for residual-risk acceptance (no merge/tag/publish without explicit authorization).
