---
title: Runtime Verification
description: Opt-in ActiveRecord query monitoring.
---

Runtime verification subscribes to `sql.active_record` notifications and records violations when protected queries run without tenant context or appear to target a different tenant.

```ruby
TenantGuard.configure do |config|
  config.runtime_mode = :report # or :strict
end
```

- `report`: logs/records violations.
- `strict`: raises on missing tenant context or cross-tenant mismatch.

Use this in development/test or controlled environments. It is opt-in and best-effort.
