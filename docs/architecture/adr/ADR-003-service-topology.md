# ADR-003 — Service Topology & Extraction Strategy

- Status: Accepted (ratified by ARB, 2026-07-24)
- Date: 2026-07-24
- Deciders: Architecture Review Board (Final Authority)
- Supersedes: Constitution Ch. 12.4 (15 independently deployed services), 12.31, 15.9
- Related: ADR-001, ADR-004, ADR-005, ADR-007
- ARB Findings: C3 (Critical), M3 (Medium) — Accept

---

## Purpose
Define the runtime service topology and the criteria by which logical modules graduate into
independently deployed services, so the platform maximizes engineering velocity pre-PMF while
preserving a clean path to microservices at scale.

## Context
Chapter 12.4 prescribes 15 independently deployed Cloud Run services (Identity, Organization,
Workspace, Profile, Conversation, AI Gateway, Skill, Work Item, Task, Notification, Analytics,
Search, Integration, Billing, Audit) from day one — each with its own pipeline, health checks,
inter-service auth, and tracing. This is enterprise-scale operational topology applied to a
pre-PMF, small team, and directly contradicts the Constitution's own "simplify features, not
architecture" principle. Ch. 12.34's dependency rules already reveal tight logical coupling.

## Problem Statement
How do we obtain clean domain boundaries and a credible microservices future without paying the
operational tax of 15 deployables before there is a paying customer?

## Decision
Adopt a **modular monolith with two day-one extractions** and explicit extraction criteria.

### Deployables at MVP
1. **`dotstrap-core` (modular monolith, one Cloud Run service):** contains the 15 domains as
   **enforced internal modules** (Identity, Organization, Workspace, Profile, Skill, Work Item,
   Task, Notification, Analytics, Search-indexer, Integration, Billing, Audit). Modules communicate
   in-process through **explicit module interfaces**, never by reaching into each other's
   persistence. Boundaries are enforced by folder structure + import-lint rules (Nx/ESLint module
   boundaries or equivalent).
2. **`ai-gateway` (separate Cloud Run service):** extracted day one. Distinct security profile
   (holds provider secrets), distinct scaling profile (LLM latency/concurrency), distinct cost
   controls, and hard residency routing (ADR-004). Must be independently rate-limited.
3. **`conversation-engine` (separate Cloud Run service):** extracted day one. Public,
   unauthenticated surface (ADR-005) with a different scaling and abuse profile than the
   authenticated monolith; isolating it limits blast radius from public traffic.

### Regional deployment
`dotstrap-core`, `ai-gateway`, and `conversation-engine` are deployed **per region** (`in`, `eu`,
`us`). The **Identity module's global anchor + membership index** (ADR-001) is deployed in the
global project and consumed by all regions.

### API Gateway (resolves M3)
- **External north–south traffic:** **Google Cloud API Gateway** (or Apigee at Enterprise Stage)
  performs authN/authZ offload, rate limiting, region resolution (from JWT `regionId`), and routing.
- **Internal module calls:** in-process within `dotstrap-core` (no network hop).
- **Service-to-service (core ↔ ai-gateway ↔ conversation-engine):** authenticated with Google
  service identities + mTLS, over Pub/Sub for async and HTTPS/gRPC for the few required synchronous
  calls.

### Service Extraction Criteria
A module graduates from `dotstrap-core` into its own deployable only when it satisfies **≥ 2** of:
1. **Independent scaling need** — its load profile diverges materially from the monolith.
2. **Conflicting deploy cadence** — it must ship on a different rhythm than the monolith.
3. **Distinct security boundary** — it handles secrets/data requiring isolation.
4. **Dedicated owning team** — a team owns it end-to-end and deployment coupling slows them.

Every extraction requires a new ADR referencing which criteria are met.

### Anticipated extraction order (guidance, not commitment)
Notification (webhook/email fan-out load) → Integration (third-party isolation) → Analytics/Search
(query load) → Billing (compliance isolation) → the remainder as team topology demands.

## Alternatives Considered
1. **15 microservices from day one (status quo).** Rejected: premature decomposition; crippling ops
   tax pre-PMF; refactoring across network boundaries is expensive while the domain is still settling.
2. **Single monolith with no enforced internal boundaries.** Rejected: degrades into a big ball of
   mud; makes future extraction impractical.
3. **Serverless-functions-per-domain.** Rejected: cold starts, fragmented observability, and
   distributed complexity without the benefits of clear service ownership.

## Trade-offs
- (+) One primary deployable → fast local dev, cheap cross-module refactoring, one CI/CD to run.
- (+) The two genuinely-different surfaces (AI, public conversation) are isolated where it matters.
- (−) Requires discipline to keep module boundaries clean (enforced by lint + review, not just
  convention).
- (−) `dotstrap-core` scales as a unit until modules are extracted; acceptable at MVP/Growth volumes.

## Consequences
- Ch. 12 is reframed: the 15 "services" are **bounded modules** (Appendix B) with clear ownership
  (Appendix C); "independent deployment per service" (12.31) applies to extracted deployables only.
- Distributed tracing still applies across `core`, `ai-gateway`, `conversation-engine`.
- The context map (Appendix B) and domain-ownership matrix (Appendix C) become the enforcement spec.

## Migration Strategy
None now. Future extraction is mechanical because module interfaces already exist: replace the
in-process interface implementation with a network client; move the module's persistence to the new
service; point CDC/events at the new boundary. Reversible by re-inlining if an extraction proves
premature.

## Implementation Notes
- Module boundaries enforced in CI (import-boundary lint). A module may depend only on published
  interfaces of other modules, never their internals or datastore.
- `min-instances ≥ 1` for `conversation-engine` and `ai-gateway` (cold-start mitigation, G8).
- Each module owns its Firestore collections; cross-module reads go through the owning module's
  interface (no shared collection access).

## Future Evolution
- Scale Stage: extract query-heavy and compliance-isolated modules per the criteria.
- Enterprise Stage: consider Apigee for advanced API management, quotas, and monetization.

## Affected Chapters
12.3–12.6, 12.10, 12.17–12.18, 12.31, 12.34, 15.9.
