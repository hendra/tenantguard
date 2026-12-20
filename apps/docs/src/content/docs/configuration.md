---
title: Configuration
description: Configure TenantGuard for your app.
---

```ruby
TenantGuard.configure do |config|
  config.tenant_model = "Organization"
  config.tenant_column = :organization_id
  config.protected_models = %w[Project Invoice Document]
  config.global_models = %w[Country Plan]
  config.runtime_mode = :disabled # :disabled, :report, :strict
  config.fail_on = "high"
  config.excluded_paths = ["vendor/", "node_modules/", "tmp/", "spec/", "test/"]
end
```

`tenant_model` and `protected_models` should be configured explicitly. Do not rely on heuristic discovery in CI gates.
