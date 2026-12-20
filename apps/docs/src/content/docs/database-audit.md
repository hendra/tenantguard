---
title: Database Audit
description: Read-only PostgreSQL checks.
---

`audit-db` performs read-only checks against a trusted database connection:

- missing tenant column
- nullable tenant column
- missing tenant index
- missing foreign key
- PostgreSQL RLS disabled / no policies / not forced

Run inside app context:

```bash
bundle exec tenantguard audit-db
```

The auditor does not modify schema, RLS, roles, or data.
