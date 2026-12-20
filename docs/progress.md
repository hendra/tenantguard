# Progress

## Current status
- Phase: M0-M13 audited; actionable RC follow-ups implemented (security scans, Ruby matrix, verify --require-db, benchmarks, release workflow)
- Date: 2026-12-21
- Branch: work/tenantguard-release-readiness
- PR: https://github.com/hendra/tenantguard/pull/2
- Verdict: GO_WITH_EXCEPTIONS (maintainer acceptance required)

## Completed in this follow-up
- Ran real gitleaks (git history) and Trivy (vuln/secret/misconfig) scans via docker; added to verify.sh and CI.
- Remediated docs Astro/Sharp HIGH/CRITICAL vulnerabilities; Trivy re-scan clean.
- Verified Ruby 3.2.11 unit suite in container (94 examples, 0 failures); expanded CI matrix to 3.2/3.3/3.4.
- Added `verify --require-db` (fails when DB audit cannot execute) and DB audit status metadata (completed/skipped/failed/unsupported).
- Verified JSON/SARIF structure and stable fingerprint/baseline behavior.
- Extended benchmarks (small/medium/large, RSS delta, report generation, runtime overhead, concurrent scan).
- Added release validation workflow (safe dry-run; publish blocked behind explicit maintainer authorization).

## Verification evidence (local)
- `make verify`: PASS (2026-12-21) including gitleaks+trivy.
- Gitleaks: 9 commits scanned, no leaks.
- Trivy: 0 HIGH/CRITICAL after docs dependency remediation.
- Ruby 3.2.11 (docker): 94 unit examples, 0 failures.
- verify --require-db: exit 2 with db_audit=unsupported when AR unavailable.
- JSON/SARIF/baseline: schema 1.0.0 / SARIF 2.1.0 / 18 findings / 18 unique fingerprints / baseline => 0.

## Remaining exceptions
- Static analysis heuristic (not proof of absence/correctness).
- Runtime SQL mismatch detection conservative/best-effort.
- Framework integrations are adapter/pattern-level, not full third-party gem matrix CI.
- Rails full matrix beyond verified 8.1.x demo/smoke not executed.

## Next
- Commit/push, verify CI on exact latest commit, run release dry-run workflow if dispatchable, then await maintainer authorization for merge/tag/publish.
