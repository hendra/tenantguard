---
title: Security
description: Security model and safe operation notes.
---

TenantGuard is a defense-in-depth auditing tool. It does not guarantee tenant isolation.

## Safe by default

- Runtime instrumentation is disabled by default.
- Database auditor is read-only.
- Static scanner parses source with Prism; it does not load or execute analyzed application code.
- Config loading (`tenantguard init`/`--config`) executes only the explicitly selected Ruby config file (trusted local config).

## Data handling

- Reports redact common secret/token/password patterns.
- HTML output escapes values.
- Runtime tracker avoids logging bind values and customer records; it records limited query metadata for violations.

## Operational guidance

- Run DB audits against staging/read replicas or trusted environments.
- Do not run destructive tests against production data.
- Review findings before suppressing with baselines.

## Reporting vulnerabilities

See [SECURITY.md](https://github.com/hendra/tenantguard/blob/main/SECURITY.md).
