---
title: Configuration
description: Configure TenantGuard for your Rails app.
---

```ruby
TenantGuard.configure do |config|
  config.tenant_model = "Organization"
  config.tenant_models = []                # optional additional tenant models
  config.tenant_column = :organization_id
  config.protected_models = %w[Project Invoice]
  config.global_models = %w[Country]
  config.runtime_mode = :disabled          # :disabled, :report, :strict
  config.fail_on = "high"                  # critical|high|medium|low|info
  config.excluded_paths = ["vendor/", "node_modules/", "tmp/", "spec/", "test/"]
  config.baseline_path = ".tenantguard-baseline.json"
  config.tenant_resolver = ->(ctx) { ctx[:context] && ctx[:context][:id] }
end
```

## Notes

- `tenant_model` is required for tenant context semantics; `protected_models` should be set explicitly for best static results.
- `runtime_mode` is disabled by default.
- The config file is Ruby code loaded explicitly by the CLI or Rails initializer; treat it as trusted project configuration.
