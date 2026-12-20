---
title: Threat Model
description: What TenantGuard can and cannot detect.
---

## In scope (v0.1.0 RC)

- Unscoped or weakly scoped ActiveRecord access patterns in Ruby source (static, heuristic).
- Missing tenant context / obvious cross-tenant mismatch signals at runtime (opt-in).
- Missing tenant columns/indexes/foreign keys and PostgreSQL RLS posture signals (read-only DB audit).
- Tenant isolation test scaffolding for RSpec/Minitest.

## Out of scope / limitations

- Proving authorization correctness or absence of vulnerabilities.
- Full ORM/SQL semantic analysis for every dynamic query shape.
- Automatic remediation of schema, RLS, or application code.
- Complete third-party gem matrix verification (Pundit/CanCanCan/Sidekiq/ActsAsTenant/etc.) beyond pattern-level adapters/tests.

## Residual risks

- Static false negatives/positives due to metaprogramming and custom abstractions.
- Runtime mismatch detection is conservative and bind inspection is best-effort.
- Misconfigured exclusions/baselines can hide real issues.

Use TenantGuard alongside code review, authorization tests, integration tests, and database constraints/RLS.
