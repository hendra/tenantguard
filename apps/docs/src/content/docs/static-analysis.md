---
title: Static Analysis
description: Prism-based static checks.
---

TenantGuard parses Ruby files with Prism and reports potential risky patterns.

## Rules

- `TG001` unscoped protected model lookup via `find` / `find_by`.
- `TG002` protected model query without explicit tenant scope.
- `TG003` unscoped relation bypass (`unscoped`).
- `TG004` bulk mutation without tenant scoping.
- `TG005` raw SQL may omit tenant condition.
- `TG006` potentially unsafe join/association traversal.
- `TG007` tenant identifier assigned from request params.
- `TG008` potential unsafe background job lookup.
- `TG009` potential unsafe export/report query.
- `TG010` default scope bypass (`unscope`).

Static findings are `potential` unless separately verified by runtime or DB evidence.
