# Progress

## Current status
- Phase: M0-M13 audited; actionable RC exceptions fixed; local verification green
- Date: 2026-12-21
- Branch: work/tenantguard-release-readiness
- PR: https://github.com/hendra/tenantguard/pull/2
- Verdict: GO_WITH_EXCEPTIONS (maintainer acceptance required)

## Completed in this session
- Re-audited code/docs/tests against M0-M13 plan (no reliance on prior report only).
- Fixed gem packaging: excluded example vendor/log/tmp/storage/sqlite junk; gem now 44KB / 69 files.
- Fixed gem metadata duplicate warning (`source_code_uri` now points to repo tree).
- Hardened tenant context storage (thread-local keyed by Fiber object, no object-id reuse risk); preserved thread/fiber isolation.
- Completed integration gaps: Sidekiq server middleware restores tenant from `tenant_id` payload; ActiveJob `perform_later_with_tenant` injects tenant_id; added tests.
- Made `verify` command real (static scan + read-only DB audit when ActiveRecord connected).
- Hardened static scanner to skip symlinks and enforce scan-root boundary; added manual proof.
- Improved README and Astro Starlight docs (rules, architecture, real CLI output, benchmark, limitations).
- Set GitHub repo topics (ruby/rails/multitenancy/security/tenant-isolation/static-analysis/rls/postgresql/sarif).
- Generated release artifacts locally: gem, SHA256SUMS, CycloneDX SBOM.

## Verification evidence
- `BUNDLE_PATH=vendor/bundle make verify` PASS (2026-12-21) after fixes.
- Unit: 92 examples, 0 failures.
- Real PostgreSQL integration: 4 examples, 0 failures (disposable postgres:16-alpine, non-superuser RLS/cross-tenant proof).
- Demo e2e: 6 examples, 0 failures.
- Targeted regressions: 38 examples, 0 failures (context/middleware/integrations/CLI); 42 examples, 0 failures (static analyzer).
- Static analyzer proof: detects TG001/TG003/TG004/TG005/TG007/TG008/TG009 on vulnerable fixtures; 0 findings on safe fixtures.
- Security: bundle-audit PASS, brakeman PASS (demo), built-in secret scan PASS. gitleaks/trivy not installed locally.
- Gem: built, inspected, installed in isolated env, clean Rails smoke passed during verify; RubyGems name check returned 404 (appears available).
- Docs: Astro Starlight build PASS.

## Known gaps / residual risks
- Static analysis is heuristic (potential findings), not proof of absence/correctness.
- Runtime cross-tenant SQL mismatch detection is conservative and bind-inspection is best-effort.
- Framework integrations are adapter/pattern-level, not full third-party gem matrix CI.
- gitleaks/trivy not installed locally; CI has no gitleaks/trivy step (bundle-audit/brakeman/built-in scan do run).

## Next actionable task
- Await maintainer authorization for merge/tag/publish. No merge, tag, release, or RubyGems publish performed.

## CI / PR status (latest)
- Commit: 77c39933470203ed3366d737fbd3effb99771f74
- Push CI: https://github.com/hendra/tenantguard/actions/runs/50659244097 (success)
- PR CI: https://github.com/hendra/tenantguard/actions/runs/50659239187 (success)
- PR: https://github.com/hendra/tenantguard/pull/2 (OPEN, MERGEABLE, mergeStateStatus=CLEAN)
