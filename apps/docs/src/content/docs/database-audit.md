---
title: Database Audit
description: Read-only PostgreSQL schema and RLS checks.
---

The database auditor performs read-only checks against a trusted ActiveRecord connection. It does not modify schemas, enable RLS, or change permissions.

## Run

```bash
bundle exec tenantguard audit-db --format text
```

`audit-db` requires ActiveRecord to be loaded and connected (typically run inside your Rails app bundle context).

## Checks

- `TGDB001` (critical): protected table missing tenant column
- `TGDB002` (high): tenant column allows NULL
- `TGDB003` (medium): missing tenant index
- `TGDB004` (medium): missing foreign key on tenant column
- `TGDB010` (low): PostgreSQL RLS not enabled
- `TGDB011` (high): RLS enabled but no policies found
- `TGDB012` (info): RLS not forced for table owner

## Safety

- Read-only SQL inspection only.
- No automatic remediation.
- Run against staging/dev or a read replica; do not run destructive operations.
