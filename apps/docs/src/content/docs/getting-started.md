---
title: Getting Started
description: Install and run TenantGuard in a Rails application.
---

## Install

```bash
bundle add tenantguard --version "~> 0.1.0.rc1"
bundle exec tenantguard init
```

This creates `config/initializers/tenantguard.rb`.

## Configure

```ruby
TenantGuard.configure do |config|
  config.tenant_model = "Organization"
  config.tenant_column = :organization_id
  config.protected_models = %w[Project Invoice Document]
  config.global_models = %w[Country Currency]
  config.runtime_mode = :disabled # :disabled, :report, :strict
  config.fail_on = "high"
end
```

## Run a static audit

```bash
bundle exec tenantguard audit --path app --format text
```

Exit codes: `0` no blocking findings, `1` blocking findings, `2` configuration/operational error.

## Generate reports

```bash
bundle exec tenantguard audit --path app --format json --output tenantguard.json
bundle exec tenantguard audit --path app --format sarif --output tenantguard.sarif
bundle exec tenantguard audit --path app --format html --output tenantguard.html
```

## Verify (static + DB when available)

```bash
bundle exec tenantguard verify --path app --format text --require-db
```

`verify` runs static analysis and also runs the read-only PostgreSQL/ActiveRecord DB auditor when an ActiveRecord connection is available.

## CI

Use the SARIF report with GitHub code scanning or fail the job on `--fail-on high`.
