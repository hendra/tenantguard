---
title: CI Integration
description: Run TenantGuard in CI.
---

```yaml
- name: TenantGuard scan
  run: bundle exec tenantguard audit --path app --format sarif --output tenantguard.sarif --fail-on high
```

Use JSON/SARIF outputs for CI artifacts and code scanning. Use baselines only for reviewed findings.
