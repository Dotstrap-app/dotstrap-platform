# Feature Security Checklist (Definition of Done — Diagrams §7.3)
- [ ] Input validated at boundary; output sanitized.
- [ ] Every query via the tenant-scoped repository (H3).
- [ ] AuthZ enforced server-side; sensitive ops re-verified (M2).
- [ ] No secret in code/config; Secret Manager + 90-day rotation (M5).
- [ ] PII classified + residency-pinned (Appendix D).
- [ ] Events via outbox with versioned schema (ADR-007).
- [ ] Abuse controls applied if public (ADR-005).
- [ ] Audit record for security-sensitive actions.
- [ ] Cross-tenant isolation test added to CI (H3).
