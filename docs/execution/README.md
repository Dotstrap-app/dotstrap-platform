# Dotstrap Engineering Execution Plan — Manifest

Version: 1.0
Status: Execution-Ready
Date: 2026-07-24
Authority: Engineering Program Management, under the FINAL & APPROVED Architecture Package.

---

## Purpose

This package is the **execution companion** to the frozen Architecture Package
(`docs/architecture/`). It translates the approved architecture into an implementation roadmap that a
senior engineering team can follow from zero to production. It **does not** redesign, modify, or
reinterpret any architecture decision.

## Governing Constraint — Architecture is Frozen

The following are **immutable** inputs to this plan. This plan implements them; it never changes them.

| Immutable Artifact | Location |
|---|---|
| Engineering Constitution | [Dotstrap.md](../../Dotstrap.md) |
| Constitution Amendments | [constitution-amendments.md](../architecture/constitution-amendments.md) |
| ADR-001 … ADR-007 | [architecture/adr/](../architecture/adr/) |
| Engineering Principles | [engineering-principles.md](../architecture/engineering-principles.md) |
| Architecture Readiness Report | [readiness-report.md](../architecture/readiness-report.md) |
| Diagrams | [diagrams.md](../architecture/diagrams.md) |
| Appendices A–L | [appendices.md](../architecture/appendices.md) |

If a conflict is ever perceived between this execution plan and an architecture artifact, the
**architecture artifact wins** and this plan is corrected (never the reverse).

## Package Contents

| File | Deliverables |
|---|---|
| [README.md](README.md) | This manifest + how to consume |
| [execution-plan.md](execution-plan.md) | Deliverables 1–20 (roadmap, orders, sprints, milestones, dependency graph, critical path, teams, testing, CI/CD, infra, DB, AI, security, feature order, risk register, tech-debt policy, release plan, prod-readiness checklist) |
| [phases.md](phases.md) | Phases 0–18, each with Goals, Deliverables, Prerequisites, Dependencies, Acceptance Criteria, Risks, Testing, Exit Criteria |

## Fixed Architectural Facts This Plan Obeys

- **Deployables (ADR-003):** exactly three at MVP — `dotstrap-core` (modular monolith, 15 bounded
  modules), `ai-gateway`, `conversation-engine`. No module is merged, split differently, or added.
- **Identity (ADR-001):** one global Firebase Auth anchor + global membership index; regional
  business-data sharding by `regionId`.
- **Data (ADR-002):** Firestore is system of record; phased read models (native → managed search →
  relational). No SQL at MVP.
- **AI (ADR-004):** residency-first routing; `ai-gateway` is the sole provider enforcement point.
- **Abuse (ADR-005):** anonymous surface metered — **launch-blocking**.
- **Public Profile (ADR-006):** Next.js SSR; Flutter for the authenticated app.
- **Events (ADR-007):** transactional outbox + idempotent consumers + versioned envelope + schema
  registry.
- **Technology set is closed.** No new technologies are introduced by this plan.

## Stage / Phase Mapping (from Appendix K)

| Architecture Stage | Execution Phases |
|---|---|
| Foundation (Phase 0) | Phases 0–2 |
| MVP (Phase 1) | Phases 3–12 + 17–18 |
| Growth (Phase 2) | Phases 13–16 + search read model, SBOM, FinOps |
| Scale/Enterprise/Platform | Out of scope for this plan (future execution cycles) |

## How to Consume

1. Read [execution-plan.md](execution-plan.md) for the cross-cutting plan (orders, teams, strategy).
2. Execute [phases.md](phases.md) sequentially; do not begin a phase until its prerequisites and the
   prior phase's exit criteria are met.
3. Gate every phase on its Acceptance + Exit criteria; gate production on the
   [Production Readiness Checklist](execution-plan.md#20-production-readiness-checklist).
