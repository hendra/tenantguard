---
title: Static Analysis
description: Prism-based static analysis rules and usage.
---

TenantGuard's static analyzer parses Ruby source with Prism (AST), not regex-only matching. It reports potential findings with rule IDs, severity, confidence, evidence, and remediation.

## Run

```bash
bundle exec tenantguard audit --path app --format text
bundle exec tenantguard audit --path app --format json --output tenantguard.json
bundle exec tenantguard audit --path app --format sarif --output tenantguard.sarif
```

## Rules (v0.1.0 RC)

| Rule | Severity | Confidence | What it detects |
|---|---|---:|---|
| TG001 | high | medium | Unscoped protected model lookup via `find` / `find_by` |
| TG002 | medium | low | Protected model query without explicit tenant scope |
| TG003 | high | high | `unscoped` bypass on protected model |
| TG004 | high | medium | Bulk mutation (`update_all`/`delete_all`/`destroy_all`) without tenant scoping |
| TG005 | medium | low | Raw SQL may omit tenant condition |
| TG006 | low | low | Join/association traversal on protected data (review point) |
| TG007 | critical | high | Tenant identifier assigned from request params |
| TG008 | medium | low | Potential unsafe background job lookup |
| TG009 | medium | low | Potential unsafe export/report query |
| TG010 | high | medium | `unscope` default scope bypass may expose cross-tenant data |

## Example (real output)

Command:

```bash
bundle exec tenantguard audit --config .tenantguard.rb --path app/controllers --format text --no-color
```

Output (vulnerable fixture):

```text
[HIGH] TG001 Unscoped protected model lookup via find
  Location: app/controllers/projects_controller.rb:4
  Model: Project
  Confidence: medium | Classification: potential
  Evidence: Project.find(params[:id])
  Message: Protected model `Project` is looked up directly. Ensure the lookup is scoped to the current tenant.
  Remediation: Scope the query through the current tenant (e.g. current_tenant.records or where(tenant_column: current_tenant.id)) and authorize access.
```

## Limitations

- Static analysis is heuristic and cannot prove absence of vulnerabilities.
- Dynamic metaprogramming, custom query abstractions, and indirect SQL can cause false negatives or false positives.
- Use `--baseline` for existing apps and review findings before suppressing.
