# TenantGuard

[![CI](https://github.com/hendra/tenantguard/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/hendra/tenantguard/actions/workflows/ci.yml)
[![RubyGems](https://img.shields.io/gem/v/tenantguard?include_prereleases)](https://rubygems.org/gems/tenantguard)
[![Gem Downloads](https://img.shields.io/gem/dt/tenantguard)](https://rubygems.org/gems/tenantguard)

Verify tenant isolation. Prevent cross-tenant data leaks.

TenantGuard is an open-source multitenancy isolation verification and security auditing toolkit for Ruby on Rails applications. It combines static analysis, opt-in runtime checks, isolation testing helpers, and PostgreSQL schema/RLS auditing to help teams find and prevent cross-tenant data exposure.

> Status: `v0.1.0-rc.2` (experimental prerelease); available on [RubyGems](https://rubygems.org/gems/tenantguard/versions/0.1.0.rc2). RC1 remains available on GitHub only. TenantGuard is a defense-in-depth tool. It does not prove the absence of cross-tenant vulnerabilities.

## Features (v0.1.0 RC scope)

- **Static analyzer (Prism AST):** detects risky unscoped lookups, unsafe bulk mutations, raw SQL missing tenant conditions, unscoped/unscope bypasses, tenant assignment from params, and risky job/export patterns.
- **Runtime verification (opt-in):** thread/fiber-aware tenant context with `with_tenant`, missing-context/cross-tenant mismatch detection hooks, and report/strict/disabled modes.
- **Isolation testing helpers:** RSpec/Minitest helpers and generators for real two-tenant isolation tests.
- **Database auditor (PostgreSQL):** read-only checks for tenant columns, nullability, foreign keys, indexes, and RLS policy/enforcement signals; reviewable remediation suggestions.
- **Framework integrations (optional):** Rails/ActiveRecord hooks, Rack middleware for request context cleanup, Sidekiq server middleware, and adapters for common patterns.
- **Reports:** terminal, JSON (versioned schema), HTML (escaped), and SARIF.
- **CLI:** `audit`, `verify`, `audit-db`, `doctor`, `rules`, `baseline`, `report`, `init`, `generate-tests`.

## Installation

Install the published prerelease from [RubyGems](https://rubygems.org/gems/tenantguard):

```ruby
gem "tenantguard", "~> 0.1.0.rc2"
```

```bash
bundle install
bundle exec tenantguard init
```

For standalone CLI use:

```bash
gem install tenantguard --version 0.1.0.rc2 --pre
tenantguard version
```

The same verified gem is also available from the [GitHub prerelease](https://github.com/hendra/tenantguard/releases/tag/v0.1.0-rc.2).

## Quick start

Configure:

```ruby
# config/initializers/tenantguard.rb
TenantGuard.configure do |config|
  config.tenant_model = "Organization"
  config.tenant_column = :organization_id
  config.protected_models = %w[Project Customer Invoice]
  config.global_models = %w[Country Currency]
  config.runtime_mode = :disabled # :disabled, :report, :strict
  config.fail_on = "high"
end
```

Run static audit:

```bash
bundle exec tenantguard audit --path app --format text
```

Generate JSON/SARIF:

```bash
bundle exec tenantguard audit --path app --format json --output tenantguard.json
bundle exec tenantguard audit --path app --format sarif --output tenantguard.sarif
```

## CLI

```text
tenantguard version
tenantguard init [--path PATH]
tenantguard doctor [--config PATH]
tenantguard audit [--path PATH] [--format text|json|html|sarif] [--output FILE] [--fail-on LEVEL] [--baseline FILE] [--exclude SUBSTR]
tenantguard verify [--path PATH] [same options as audit] [--require-db]  # static scan + DB audit when ActiveRecord is connected
tenantguard audit-db [--format text|json|html|sarif] [--output FILE]
tenantguard rules
tenantguard baseline --path PATH --output .tenantguard-baseline.json
tenantguard report path/to/report.json [--format html|sarif|text|json]
tenantguard generate-tests [rspec|minitest] [--output PATH]
```

Exit codes:
- `0` - successful execution with no blocking findings
- `1` - findings violate configured security policy
- `2` - configuration or operational error

Notes:
- `audit` / `scan` performs static analysis (Prism AST). It does not load or execute analyzed application code.
- `verify` runs static analysis and also runs the read-only DB auditor when ActiveRecord is connected. Use `--require-db` to fail when DB audit cannot execute.
- `audit-db` requires an ActiveRecord connection in a trusted Rails/bundler context.

## Configuration

```ruby
TenantGuard.configure do |config|
  config.tenant_model = "Organization"      # primary tenant model
  config.tenant_models = []                 # additional tenant models
  config.tenant_column = :organization_id   # tenant foreign key
  config.protected_models = ["Project"]     # must be tenant-scoped
  config.global_models = ["Country"]        # intentionally shared
  config.strict_mode = false
  config.runtime_mode = :disabled           # :disabled, :report, :strict
  config.fail_on = "high"                   # critical|high|medium|low|info
  config.excluded_paths = ["vendor/", "spec/"]
  config.baseline_path = ".tenantguard-baseline.json"

  # Trusted tenant resolver (optional)
  config.tenant_resolver = ->(ctx) { ctx[:context] && ctx[:context][:id] }
end
```

Never silently treat an unresolved tenant as unrestricted access. In strict/runtime checks, missing context is reported or raised.

## Static analysis

The static analyzer uses Prism AST parsing (not regex-only matching). It reports **potential** or **verified** findings with rule IDs, severity, confidence, evidence, and remediation.

Limitations:
- Static analysis cannot prove absence of cross-tenant vulnerabilities.
- Dynamic metaprogramming, custom abstractions, and indirect SQL may produce false negatives or false positives.
- Use `--baseline` for existing apps and review findings before suppressing.

## Runtime verification

Runtime verification is opt-in and disabled by default.

```ruby
TenantGuard.configure do |config|
  config.runtime_mode = :report # or :strict
end

TenantGuard.with_tenant(current_organization) do
  # tenant-scoped work
end
```

Modes:
- `disabled` - no runtime checks
- `report` - record/report violations
- `strict` - raise on violations

Runtime instrumentation avoids logging secrets, SQL bind values, or customer records.

## Database auditor

The PostgreSQL auditor performs read-only inspection:

```bash
bundle exec tenantguard audit-db --format text
```

It checks tenant columns, nullability, foreign keys, tenant-aware indexes, and RLS enablement/policies where available. It does **not** modify schemas, enable RLS, or change permissions.

## Testing helpers

Generate specs:

```bash
bundle exec tenantguard generate-tests rspec
bundle exec tenantguard generate-tests minitest
```

Use real test databases and at least two tenants. Never run destructive isolation tests against production databases.

## Reports

- Text: human-readable terminal output
- JSON: versioned schema (`schema_version: 1.0.0`)
- HTML: self-contained, escaped output
- SARIF: 2.1.0 for code scanning

## Development

```bash
make setup
make lint
make test
make build
make verify
```

## Supported versions

- Ruby: 3.2, 3.3, and 3.4 verified (CI matrix; Ruby 3.2.11 unit suite also verified in container). Gemspec requires Ruby >= 3.2.0.
- Rails/ActiveRecord: Rails 7.1+ APIs targeted; CI/demo verification uses Rails 8.1.x with real PostgreSQL and SQLite demo flows. Other Rails versions are not claimed as fully verified.
- PostgreSQL: real PostgreSQL integration verified (disposable postgres:16-alpine, non-superuser RLS/cross-tenant proof).
- Framework adapters: Rails/ActiveRecord runtime hooks, Rack middleware, ActiveJob/Sidekiq middleware patterns, and cache-key helper are provided as integration primitives (not a full third-party gem matrix CI).

## Known limitations

- Static analysis is heuristic and reports potential findings; it cannot prove authorization correctness or absence of cross-tenant vulnerabilities.
- Runtime cross-tenant SQL mismatch detection is conservative and bind inspection is best-effort (literal/bind mismatch cases covered by tests; complex ORM SQL may be missed).
- `verify`/`audit-db` database checks require a trusted Rails/ActiveRecord context and a live DB connection.
- Database auditor is read-only and provides reviewable findings/remediation; it does not change schemas, RLS, or permissions.
- Some integrations are adapter/pattern-level; validate in your application before relying on them as enforcement.

## Security

See [SECURITY.md](SECURITY.md). TenantGuard does not load or execute arbitrary analyzed application code during static scans. Runtime/DB checks require loading a trusted Rails application context.

## License

Apache-2.0. See [LICENSE](LICENSE).
