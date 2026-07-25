<!-- Path: .github/PULL_REQUEST_TEMPLATE.md | Owner: PLT -->
## What & why
<!-- Link the phase (docs/execution/phases.md) and issue. -->

## Architecture compliance (FROZEN — all must be true)
- [ ] No ADR / Constitution / architecture doc modified.
- [ ] No new technology introduced (Ch.4).
- [ ] Module boundaries respected — no merges/splits (ADR-003, Appendix B).
- [ ] Persistence only via tenant-scoped repository (Principle 6).
- [ ] Events emitted via transactional outbox + versioned schema (ADR-007).
- [ ] AI access only through ai-gateway (ADR-004), if applicable.
- [ ] Anonymous surface changes keep abuse controls intact (ADR-005), if applicable.

## Definition of Done (Diagrams §7.3 security checklist)
- [ ] Input validated at boundary; output sanitized.
- [ ] Tenant isolation test added/passing (H3).
- [ ] AuthZ enforced server-side; sensitive ops re-verified (M2).
- [ ] No secrets in code/config (M5).
- [ ] Tests pass (unit + contract + relevant gates).
- [ ] Docs updated (Principle 19).

## Testing
<!-- What was tested and how. -->
