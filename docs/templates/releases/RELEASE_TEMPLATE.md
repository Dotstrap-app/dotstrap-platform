# Release: <deployable> <version> — <region>
<!-- Owner: SRE | Staged GA per Exec §19. Deployables: core|ai-gateway|conversation-engine -->
## Scope / changes
## Pre-flight (must be green)
- [ ] CI green (arch guardrails, tests, contracts)
- [ ] Production Readiness Checklist items relevant to this change (Exec §20)
- [ ] Region has >=1 permitted AI provider (ADR-004) — if AI-affecting
- [ ] Feature flags + rollback verified
## Rollout
- [ ] Canary in region
- [ ] Promote on healthy SLOs; freeze on error-budget breach (G3)
## Rollback plan
## Post-release monitoring
