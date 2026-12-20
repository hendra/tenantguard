# Release Readiness Report

- Version: 0.1.0-rc.1
- Verdict: GO_WITH_EXCEPTIONS
- Date: 2026-12-21
- Branch: work/tenantguard-release-readiness
- PR: https://github.com/hendra/tenantguard/pull/2
- Latest locally verified commit before this follow-up: 0842dba26813591a3ac68a30732c3e9f8d8dce63
- Follow-up commit (this audit/fix pass): 77c39933470203ed3366d737fbd3effb99771f74
- CI (follow-up commit): push https://github.com/hendra/tenantguard/actions/runs/50659244097 (success), PR https://github.com/hendra/tenantguard/actions/runs/50659239187 (success)

## Summary
The RC was independently re-audited. Actionable packaging/integration/CLI/hardening issues were fixed and full local verification passed. Remaining exceptions are inherent scope/coverage limits and missing local/CI gitleaks+trivy tooling. No publish/merge/tag actions performed.

## Resolved exceptions (this follow-up)
- Gem packaging bloat/junk: gem now 44KB, 69 files; excludes example vendor/log/tmp/storage/sqlite artifacts.
- Duplicate metadata URI warning: `source_code_uri` set to repository tree URL.
- Context isolation hardening: replaced fiber object-id keying with Fiber-object keys in thread-local storage (avoids id reuse risk; thread/fiber isolation tests pass).
- Sidekiq integration gap: server middleware restores tenant from job `tenant_id` and clears after execution.
- ActiveJob placeholder: `perform_later_with_tenant` injects tenant_id into args.
- `verify` placeholder behavior: now runs static scan + read-only DB audit when ActiveRecord is connected.
- Static scan boundary hardening: skips symlinks and enforces scan root.

## Verification (actual)
- `make verify`: PASS (2026-12-21) after fixes.
- Lint/syntax: PASS.
- Unit: 92 examples, 0 failures.
- Real PostgreSQL integration: 4 examples, 0 failures (disposable postgres:16-alpine, non-superuser RLS/cross-tenant proof).
- Isolation: PASS (context thread/fiber/middleware/runtime).
- Demo e2e: 6 examples, 0 failures (secure demo + vulnerable fixtures scan).
- Targeted regressions: 38 examples, 0 failures; static analyzer 42 examples, 0 failures.
- Gem build/install: PASS; isolated gem install + clean Rails smoke PASS during verify.
- Gem package inspection: 69 files, no vendor/log/tmp/sqlite/node_modules junk.
- Docs build: PASS (Astro Starlight).

## Security audit
- Bundle Audit: PASS (local verify; Gemfile.lock present).
- Brakeman (demo Rails app): PASS.
- Built-in secret pattern scan: PASS.
- Gitleaks: not installed locally; no CI gitleaks step.
- Trivy: not installed locally; no CI trivy step.
- Code checks: static analyzer uses Prism + file reads only (no load/eval of analyzed app code); DB auditor read-only SQL with quoted identifiers; HTML reporter escapes output; base reporter redacts common secret patterns; runtime mode defaults to disabled.

## Compatibility
- Ruby: 3.3 and 3.4 verified by CI matrix; gemspec requires >= 3.2.0.
- Rails: Rails 8.x demo/clean-app smoke verified; APIs target Rails/ActiveRecord 7.1+ patterns.
- PostgreSQL: real PG 16 integration verified.

## Remaining exceptions (accepted risk / follow-up)
1. Static analysis is heuristic (potential findings), cannot prove authorization correctness or absence of vulnerabilities.
2. Runtime cross-tenant SQL mismatch detection is conservative and bind-inspection is best-effort.
3. Framework integrations are adapter/pattern-level, not full third-party gem matrix CI.
4. Gitleaks/Trivy not installed locally and not wired into CI.

## Release artifacts (local)
- Gem: `tenantguard-0.1.0.rc1.gem` (44KB)
- SHA256: recorded in `dist/SHA256SUMS`
- SBOM: `dist/sbom.cdx.json` (CycloneDX 1.5, no runtime deps)

## Non-actions
- No PR merge, no tag, no GitHub release, no RubyGems publish.
- No force-push, no security ruleset bypass, no destructive prod actions.
