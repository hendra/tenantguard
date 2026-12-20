---
title: Security
description: Security policy and safe use.
---

- No arbitrary code execution during static scanning.
- Runtime instrumentation is opt-in and disabled by default.
- DB auditor is read-only.
- Reporters escape HTML and redact obvious secret patterns.
- Do not run destructive tests against production data.

See `SECURITY.md` in the repository for reporting.
