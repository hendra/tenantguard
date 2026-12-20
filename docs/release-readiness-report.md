# Release Readiness Report

- Version: 0.1.0-rc.1
- Verdict: GO_WITH_EXCEPTIONS
- Date: 2026-12-21
- Branch: work/tenantguard-release-readiness
- PR: https://github.com/hendra/tenantguard/pull/2

## Summary
Actionable security-scan, compatibility, CLI, benchmark, and release-automation blockers were addressed. Local verification is green. Remaining items are documented scope/coverage limits (not hidden).

## Resolved in this follow-up
- Gitleaks: real git-history scan executed (docker `ghcr.io/gitleaks/gitleaks:v8.24.2`, 9 commits, no leaks). Added to `scripts/verify.sh` and CI security job.
- Trivy: real fs vuln/secret/misconfig scan executed (docker `aquasec/trivy:0.61.1`, HIGH/CRITICAL). Initial scan found Astro/Sharp HIGH/CRITICAL issues in docs lockfile; remediated by upgrading Astro/Starlight/Sharp; re-scan clean (0). Added to verify.sh and CI.
- Ruby compatibility: Ruby 3.2.11 unit suite passed in container (94 examples, 0 failures). CI matrix expanded to 3.2, 3.3, 3.4. Gemspec remains `>= 3.2.0`.
- Rails compatibility: Rails 8.1.x demo e2e and clean `rails new` smoke verified by make verify. AR 7.1+ API target. Full 7.1-8.x matrix not executed (documented).
- Verify CLI: `--require-db` added; verify fails when required DB audit cannot execute; JSON metadata reports DB audit status (`completed/skipped/failed/unsupported`).
- JSON/SARIF/baseline: JSON schema 1.0.0 with metadata; SARIF 2.1.0; 18 vulnerable-fixture findings / 18 unique fingerprints; baseline filters to 0.
- Benchmarks: small/medium/large scan, RSS delta, report generation, runtime overhead, concurrent scan recorded with environment details.
- Release workflow: `.github/workflows/release.yml` added (validation, package inspection, isolated install, checksums, SBOM, artifact upload). Publish job gated by workflow_dispatch input + protected environment and explicit placeholder (no publish).

## Verification evidence
- `BUNDLE_PATH=vendor/bundle make verify`: PASS (2026-12-21) including gitleaks+trivy.
- Security: gitleaks PASS, trivy PASS (0 HIGH/CRITICAL), bundle-audit PASS, brakeman PASS, built-in secret scan PASS.
- Ruby 3.2.11 container: 94 unit examples, 0 failures.
- Real PG integration: 4 examples, 0 failures (make verify). Demo e2e: 6 examples, 0 failures.
- verify --require-db: exit 2, db_audit=unsupported when ActiveRecord unavailable.
- Gem: built/inspected/isolated install/clean Rails smoke PASS.

## Remaining exceptions
1. Static analysis is heuristic (potential findings), not proof of absence/correctness.
2. Runtime cross-tenant SQL mismatch detection is conservative and bind-inspection best-effort.
3. Framework integrations are adapter/pattern-level, not full third-party gem matrix CI with real Sidekiq/ActsAsTenant/Pundit/CanCanCan/ActiveStorage version matrices.
4. Rails compatibility verified on Rails 8.1.x path; broader Rails matrix not executed.

## Non-actions
- No PR merge, no tag, no GitHub release, no RubyGems publish.
- No security ruleset bypass. No force push. No money spent.
