# TenantGuard Agent Instructions

## Project
- Name: TenantGuard
- Repo: hendra/tenantguard
- Gem: tenantguard
- License: Apache-2.0
- Target: v0.1.0-rc.1

## Rules
- Follow the global coding-agent rules in /home/hendra/.config/agent-rules/AGENTS.md.
- Work continuously through milestones M0-M13.
- Do not mark placeholder/skipped/unverified work as complete.
- Use real verification; if a check fails, investigate, fix, re-run.
- Never expose credentials, spend money, force-push, delete user data, or weaken security controls.
- No em dash character in user-visible text.

## Required tracking files
- docs/implementation-plan.md
- docs/progress.md
- docs/release-status.json
- docs/release-readiness-report.md

## Verification discipline
- Run smallest sufficient proof during development.
- Before marking milestones complete, run relevant tests/checks and record evidence.
- `make verify` must propagate non-zero exit codes.

## Safety
- No destructive DB operations against production.
- No automatic RLS/schema/permission changes.
- No loading/executing arbitrary analyzed app code during static scans.
- Runtime/DB checks require trusted Rails app context.
