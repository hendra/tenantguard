# Security Policy

## Supported versions

| Version | Supported |
| --- | --- |
| 0.1.0-rc.1 | Experimental prerelease |

## Reporting a vulnerability

Please do not open public issues for security vulnerabilities.

Report vulnerabilities privately to the maintainers via GitHub private vulnerability reporting (when enabled) or by contacting the repository owner. Include:

- affected version
- reproduction steps or proof of concept
- impact assessment
- suggested remediation (if available)

We will acknowledge reports and work on a fix or mitigation.

## Security notes

- TenantGuard is a defense-in-depth tool and cannot prove absence of cross-tenant vulnerabilities.
- Static scans do not execute analyzed application code.
- Runtime and database checks require a trusted Rails/application context.
- Do not run destructive isolation tests against production databases.
- Report outputs redact common secret patterns, but operators should still review outputs before sharing.
