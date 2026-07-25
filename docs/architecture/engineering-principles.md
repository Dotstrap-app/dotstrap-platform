# Dotstrap Engineering Principles

Version: 1.0
Status: Permanent — changes require an ADR approved by the Engineering Governance Board (Ch. 20.33).

These principles are the constitutional layer beneath every architecture decision. When two
valid designs compete, the one that better satisfies these principles wins. They are ordered by
precedence: a higher principle overrides a lower one in conflict.

---

## 1. Architecture before implementation
No production code is written against an unresolved foundational decision. Load-bearing choices
(identity, data platform, service topology, AI residency, abuse protection) are settled by ADR
before scaffolding. *(Source: ARB Phase 1; Ch. 20.5.)*

## 2. Feature simplicity over architectural simplicity
We never simplify the architecture to ship faster; we ship fewer features on the correct
architecture. The domain model, folder structure, repository pattern, AI Gateway, routing, and
event backbone are built to their final shape from day one. *(Source: MVP Addendum "Golden Rule".)*

## 3. Simplicity over cleverness
The simplest design that satisfies the requirement and the principles above wins. Complexity must
be justified in an ADR. A modular monolith is simpler than 15 microservices and is therefore the
default. *(Source: ADR-003.)*

## 4. Work Items are the system of record
The Work Item is the platform's core aggregate. Every feature exists to create, enrich, route,
or complete a Work Item. Firestore is the system of record for Work Items; all query/search read
models are derived and eventually consistent. *(Source: Ch. 9; ADR-002.)*

## 5. Events are immutable and reliably delivered
Domain events are append-only facts. They are emitted via the transactional outbox — never by a
naive dual-write. Every event consumer is idempotent. *(Source: ADR-007; Ch. 12.13.)*

## 6. Repositories own persistence — no direct datastore access
UI, services, and AI code never touch Firestore/Storage/search directly. All persistence flows
through tenant-scoped repositories that inject `regionId` + `workspaceId` on every operation.
Raw datastore access outside the repository layer is lint-blocked. *(Source: H3; Ch. 13.17.)*

## 7. Multi-tenancy is enforced, not documented
Tenant isolation is a code-enforced invariant with automated cross-tenant-leak tests in CI, plus
Firestore Security Rules as defense-in-depth. A written rule is not a control. *(Source: H3.)*

## 8. Security by default, privacy by design
Every request is authenticated and authorized independently (zero-trust). PII is classified,
residency-pinned, retention-bounded, and erasable across every store (Firestore, search,
warehouse, backups). Secrets live only in Secret Manager and rotate every 90 days.
*(Source: Ch. 14; M5; M6; G6.)*

## 9. AI providers are abstracted behind the AI Gateway
No application code calls an LLM provider directly. The Gateway enforces authentication, cost
budgets, residency routing, failover, and observability. Region is a **hard** routing constraint,
not an optimization input. *(Source: ADR-004; Ch. 8.5.)*

## 10. The anonymous surface is always metered
The public, unauthenticated Conversation surface enforces per-session and per-profile token/message
budgets and cost-based circuit breakers before any inference is billed. Bot challenges are
anomaly-triggered, never blanket. *(Source: ADR-005.)*

## 11. Everything is versioned
Schemas, APIs, prompts, skills, events, and design tokens carry explicit versions. Semantic
Versioning governs public contracts. *(Source: Ch. 11.27, 20.14.)*

## 12. Every breaking change requires an ADR and a migration path
Public APIs, event payloads, and SDK contracts maintain backward compatibility whenever practical.
Breaking changes require an ADR, a deprecation window, and a documented migration.
*(Source: Ch. 20.6, 20.20.)*

## 13. Every migration is reversible
Schema and data migrations are backward compatible, incremental, observable, and reversible.
No breaking migration runs directly in production. *(Source: Ch. 11.34.)*

## 14. Feature flags before branching
New functionality ships behind flags for staged rollout, experimentation, and emergency
disablement. Flags are temporary and cleaned up after adoption. *(Source: Ch. 2.23, 16.28.)*

## 15. Observability is mandatory
If it cannot be logged, traced, measured, and alerted, it cannot be deployed. Every request carries
a correlation ID, trace ID, `regionId`, and `workspaceId`. *(Source: Ch. 2.22, 15.18.)*

## 16. Reliability is quantified
Every Tier-1 service has explicit SLOs, SLIs, RTO, and RPO, governed by an error-budget policy that
can freeze releases when the budget is exhausted. *(Source: H9; G3; Appendix J.)*

## 17. Modular monolith before microservices; extract only when justified
Services are extracted only when a module meets the documented extraction criteria (≥2 of:
independent scaling, conflicting deploy cadence, distinct security boundary, dedicated owning team).
AI Gateway and Conversation Engine are the only day-one extractions. *(Source: ADR-003.)*

## 18. Consistency beats novelty
Approved, stable technologies are preferred over trendy alternatives. New frameworks, databases,
or infrastructure require an Architecture Review. *(Source: Ch. 4.1, 4.34.)*

## 19. Documentation is part of "done"
No module, API, event, or component is complete without documentation. The narrative Constitution,
ADRs, and appendices are maintained alongside code. *(Source: Ch. 20.10.)*

## 20. Future engineers are the primary stakeholder
Systems are designed to remain understandable after many years: clear ownership, replaceable
components, stable interfaces, strong documentation, automated validation. *(Source: Ch. 20.32.)*
