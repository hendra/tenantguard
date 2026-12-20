---
title: CI Integration
description: Run TenantGuard in CI and publish SARIF.
---

## GitHub Actions (example)

```yaml
- name: TenantGuard scan
  run: bundle exec tenantguard audit --path app --format sarif --output tenantguard.sarif --fail-on high

- name: Upload SARIF
  uses: github/codeql-action/upload-sarif@v3
  with:
    sarif_file: tenantguard.sarif
```

## Notes

- Use `--baseline` to suppress reviewed existing findings while fixing incrementally.
- Keep runtime mode disabled in CI unless running explicit runtime integration tests.
- `tenantguard verify` can be used in app test jobs where a DB is available.
