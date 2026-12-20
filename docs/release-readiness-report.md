# Release Readiness Report

- Version: 0.1.0-rc.1
- Verdict: GO_WITH_EXCEPTIONS
- Date: 2026-12-21
- Branch: work/tenantguard-release-readiness
- PR: https://github.com/hendra/tenantguard/pull/2
- Target repo: hendra/tenantguard

## Summary
TenantGuard v0.1.0-rc.1 foundation and release-readiness gates are implemented and verified locally. The release is suitable for an experimental RC only with maintainer acceptance of documented residual risks.

This follow-up session re-verified the codebase (not relying on prior report) and expanded requested Prism analyzer safe/unsafe fixture coverage (find/where/find_by, bulk writes, raw SQL, nested associations, exports, jobs), CLI format/baseline/exclusion/fail-on/exit-code tests, and runtime ActiveRecord notification/context cleanup/concurrent+fiber isolation coverage. Full local `make verify` passed.

## Verified gates
- Lint/syntax: PASS (local `make verify`)
- Unit tests: PASS (92 examples, 0 failures)
- Real PostgreSQL integration (disposable container, non-superuser RLS/cross-tenant proof): PASS (4 examples, 0 failures; verify gate sets TENANTGUARD_REQUIRE_PG=1)
- Isolation tests (thread/fiber/context/middleware/runtime): PASS
- Demo e2e (secure Rails SaaS + local-only vulnerable fixtures scan): PASS (6 examples, 0 failures)
- Security scans (bundle-audit, brakeman on demo, built-in secret pattern check): PASS
- Benchmark: PASS
- Gem build: PASS (`tenantguard-0.1.0.rc1.gem`)
- Isolated gem install + clean Rails app smoke: PASS
- Docs build (Astro Starlight): PASS

## GitHub evidence
- Latest previously verified commit: `e2fae34ca2f34c739fcc31f91e30c1d313c86796`
- CI push run (previous commit): https://github.com/hendra/tenantguard/actions/runs/50654453340 (success)
- CI PR run (previous commit): https://github.com/hendra/tenantguard/actions/runs/50654458692 (success)
- Branch protection on `main`: required checks `test (3.3)`, `test (3.4)`, `docs`, `security` (strict), force-push/delete disabled.
- Follow-up commit from this session: pending push/CI verification.

## Residual risks (maintainer acceptance required)
1. Static analysis is heuristic (potential findings) and cannot prove authorization correctness.
   - Mitigation: potential/verified classification, threat model/docs, runtime/DB verified checks.
   - Review by: 2027-01-21
2. Runtime cross-tenant SQL mismatch detection is conservative and bind-inspection is best-effort.
   - Mitigation: opt-in modes, tested missing-context/literal mismatch paths, documented limits.
   - Review by: 2027-01-21
3. Sidekiq/ActsAsTenant/Pundit/CanCanCan/ActiveStorage coverage is adapter/pattern-level, not full third-party gem matrix CI.
   - Mitigation: adapters/pattern tests + real AR/ActiveJob/cache/PG/Rails demo; expand matrix before stable release.
   - Review by: 2027-01-21

## Non-actions (by policy)
- No PR merge, no tag, no GitHub release, no RubyGems publish.
- No force-push, no unrelated-project changes.
