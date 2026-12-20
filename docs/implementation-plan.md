# TenantGuard Implementation Plan

Target: v0.1.0-rc.1 (experimental prerelease)

## Milestones

- M0 Project foundation: gem structure, packaging, metadata, baseline docs, tests/CI skeleton.
- M1 Configuration and tenant discovery: config API, validation, tenant context, resolver, model registry.
- M2 Static analyzer: Prism AST rules, CLI scan, findings, baseline.
- M3 Runtime isolation verification: opt-in instrumentation, context/mismatch detection, safe modes.
- M4 Automated isolation testing: RSpec/Minitest helpers, generators, real two-tenant fixtures.
- M5 Database security auditor: PostgreSQL read-only checks, RLS/constraints/index inspection.
- M6 Framework integrations: Rails/AR/ActiveJob/Sidekiq/ActsAsTenant/Pundit/CanCanCan/ActiveStorage/cache adapters.
- M7 CLI and generators: full commands/options/exit codes, Rails generators.
- M8 Security reporting: text/JSON/HTML/SARIF, dedupe/fingerprints/filtering/redaction.
- M9 Demo Rails app: secure default + vulnerable test fixtures, Docker, acceptance tests/screenshots.
- M10 Testing and benchmarks: unit/integration/PG/CLI/security regressions, benchmarks.
- M11 Security hardening and docs: threat model, security tooling, Astro Starlight docs.
- M12 GitHub setup and CI/CD: repo, workflows, templates, protection/settings verification.
- M13 Final verification and release prep: verify gates, gem build/install, checksums/SBOM, release readiness.

## Current execution strategy
1. Build working gem core (M0-M2, part of M7/M8) first so `audit` works on real code.
2. Add tests and fix failures.
3. Implement runtime/db/integrations/testing helpers.
4. Build demo app and acceptance tests.
5. Harden, document, CI/repo setup, final verification.
