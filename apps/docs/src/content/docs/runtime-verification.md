---
title: Runtime Verification
description: Opt-in runtime tenant context and query checks.
---

Runtime verification is opt-in and disabled by default.

## Modes

- `disabled` (default): no runtime checks
- `report`: record/log violations
- `strict`: raise on violations

## Configure

```ruby
TenantGuard.configure do |config|
  config.runtime_mode = :report # or :strict
end
```

## Set tenant context

```ruby
TenantGuard.with_tenant(current_organization) do
  # tenant-scoped work
end
```

Tenant context is thread/fiber-aware and is cleared/restored by `with_tenant`.

## What it detects

- Missing tenant context for protected-model queries (report/strict)
- Conservative cross-tenant SQL mismatch detection (literal/best-effort bind cases)

## Integrations

- Rack middleware: clears context after each request (enabled by Rails engine when runtime mode is not disabled).
- Sidekiq middleware: client injects `tenant_id`; server restores/clears context.
- ActiveJob integration: reads `tenant_id` from job args hash and sets/clears context.
- Cache helper: `TenantGuard::Integrations::Cache.tenant_key(key)` namespaces keys by tenant.

## Limits

- Bind inspection is best-effort and conservative.
- Runtime checks do not prove authorization correctness.
- Keep disabled in production unless explicitly enabled and tested.
