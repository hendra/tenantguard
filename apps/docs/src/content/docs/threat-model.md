---
title: Threat Model
description: What TenantGuard can and cannot prove.
---

## In scope

- accidental unscoped ActiveRecord lookups
- missing tenant context in runtime queries
- obvious tenant-id assignment from request params
- schema/RLS posture checks in PostgreSQL

## Out of scope / limitations

- proving business authorization correctness
- detecting every indirect data leak (caches, logs, exports, analytics)
- dynamic SQL built outside analyzed patterns
- non-Rails ORMs and custom data access layers

TenantGuard is a defense-in-depth tool, not proof of perfect isolation.
