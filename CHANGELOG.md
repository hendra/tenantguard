# Changelog

## 0.1.0-rc.2 - 2026-12-21

### Fixed
- Declared `prism` as a runtime dependency so static analysis works in pristine Ruby 3.2 environments without Bundler-provided development dependencies.
- Updated release workflow to support RubyGems Trusted Publishing (OIDC) with protected environment and no long-lived credentials.

## 0.1.0-rc.1 - 2026-12-21

### Added
- Initial TenantGuard gem structure and CLI (`audit`, `verify`, `audit-db`, `doctor`, `rules`, `baseline`, `report`, `init`, `generate-tests`).
- Prism-based static analyzer rules (TG001-TG010) with JSON/HTML/SARIF/text reporters.
- Opt-in runtime tenant context (thread/fiber-aware), Rack middleware, and ActiveRecord SQL notification tracker.
- Read-only PostgreSQL database auditor checks (TGDB001-TGDB004, TGDB010-TGDB012).
- RSpec/Minitest isolation helpers and generator templates.
- Rails demo app, docs site, CI workflow, and security verification scripts.

### Fixed (RC readiness follow-up)
- Gem packaging excludes vendored/log/tmp/sqlite artifacts from examples; built gem contains only intended files.
- Resolved duplicate gem metadata URI warning (`homepage_uri` / `source_code_uri`).
- Tenant context storage hardened to avoid fiber object-id reuse risk while preserving thread/fiber isolation.
- Sidekiq server middleware restores tenant context from job payload `tenant_id` (set by client middleware) and clears context after execution.
- ActiveJob `perform_later_with_tenant` helper injects `tenant_id` into enqueued job args.
- `verify` command runs static analysis and attempts read-only DB audit when ActiveRecord is connected.
- Static scanner skips symlinks and enforces scan-root path boundary.

### Security and release verification follow-up
- Added real gitleaks (git history) and Trivy (vuln/secret/misconfig) scans to verify script and CI security job.
- Remediated docs dependency vulnerabilities by upgrading Astro/Starlight/Sharp (Trivy HIGH/CRITICAL findings cleared).
- Extended CI Ruby matrix to 3.2, 3.3, 3.4 (Ruby 3.2.11 unit suite verified locally via container).
- Added `--require-db` verification mode; verify reports DB audit status (completed/skipped/failed/unsupported) and fails when required DB audit cannot run.
- Added JSON report metadata for check status; verified JSON/SARIF structure and stable baseline fingerprints.
- Extended benchmarks (small/medium/large scan, RSS delta, report generation, runtime overhead, concurrent scan).
- Added release validation workflow (build/package inspection/isolated install/checksums/SBOM/artifact upload) with publish gated behind explicit maintainer authorization.
