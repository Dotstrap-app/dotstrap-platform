# ADR-002 — Data Platform & Read Model

- Status: Accepted (ratified by ARB, 2026-07-24)
- Date: 2026-07-24
- Deciders: Architecture Review Board (Final Authority)
- Supersedes: Conflicting statements in Constitution Ch. 4.12, 3.19, 17.27
- Related: ADR-001, ADR-007
- ARB Findings: C2 (Critical), H6 (High), H7 (High) — Accept with Modification (phased)

---

## Purpose
Define the data platform so the Work Item Engine — the platform's most-used, query-heavy surface —
scales without a future re-platform, while preserving the Constitution's minimalism at MVP.

## Context
The Constitution mandates "Firestore. No SQL database until justified" (Ch. 4.12) and places the
Inbox/Work Item filtering, search, custom fields, and reporting on Firestore (Ch. 9, 11, 18.26).
Firestore has no joins, no native full-text search, no arbitrary OR-across-fields, and composite
index growth becomes unmanageable under per-tenant custom fields. The Inbox (Ch. 5.28, 9.11) is the
most-used authenticated screen and needs multi-field filtering, free-text search, date ranges, and
custom-field queries. "Search Service" (Ch. 3.19) and "Data Warehouse" (Ch. 17.27) were referenced
but never named.

## Problem Statement
How do we serve rich Work Item / Inbox query and search workloads at millions-of-users scale without
(a) adopting heavyweight relational + search infrastructure before PMF, or (b) forcing a mid-life
migration of the core aggregate?

## Decision
Adopt a **phased CQRS-style split** with the write-side contract designed now and read-side
capability introduced as scale demands it. The write path is architected day one to emit the events
the read models consume, so no future migration of the core object is required.

### System of record (all stages)
- **Firestore (regional)** is the **system of record** for Work Items, Conversations, Messages,
  Tasks, and all operational aggregates. High-volume, append-only data (Messages, Events, Audit
  Logs) stays on Firestore permanently.

### Read / query models (phased)
- **MVP:** Firestore native queries only. Inbox exposes the limited filter set Firestore supports
  natively (status, priority, assignee, single-field sorts) using a small, fixed set of composite
  indexes. No free-text search yet.
- **Growth:** Introduce a **managed search read model** — **Typesense** (self-hosted on Cloud Run)
  or **Algolia** (fully managed) for ≤ Scale volumes; **Elasticsearch** reserved for Scale.
  The read model is fed by **CDC**: Firestore trigger → outbox event (ADR-007) → Pub/Sub →
  indexer → search store. This serves Inbox filtering, full-text search, and date-range queries.
  Consistency: **eventually consistent**, target lag ≤ 5 seconds.
- **Scale/Enterprise:** If custom-field query complexity or reporting joins exceed the search
  store's capability, promote the Work Item **read model** to a relational store
  (**Cloud SQL / AlloyDB for PostgreSQL**), fed by the same CDC pipeline. The write path is unchanged.

### Custom fields (H6) — Enterprise
Per-workspace custom-field filtering (Ch. 18.26) is served exclusively by the **search/read model**,
never by Firestore composite indexes. This resolves the index-explosion risk. Design is covered now;
implementation lands at Enterprise Stage.

### Analytics warehouse (H7)
- **BigQuery** is the named analytical warehouse (Ch. 17.27), fed by the event stream (ADR-007) via
  Pub/Sub → BigQuery subscription. It is **separate** from the operational search read model and is
  never queried on the request path.

### Named components (resolves H7)
| Role | Technology |
|---|---|
| System of record | Firestore (regional) |
| Binary storage | Cloud Storage (regional) |
| Operational search / Work Item read model | Typesense/Algolia (Growth) → Elasticsearch (Scale) |
| Relational read model (conditional) | Cloud SQL / AlloyDB PostgreSQL (Scale+) |
| Analytical warehouse | BigQuery |
| Event bus / CDC transport | Pub/Sub |

## Alternatives Considered
1. **Firestore only (status quo).** Rejected: hard ceiling on Inbox search/filter — the core UX.
2. **Relational primary from day one.** Rejected for MVP: operational surface + eventual-consistency
   reconciliation before PMF with no user benefit at current volumes.
3. **Search engine as system of record.** Rejected: search engines are read-optimized, not durable
   transactional stores; violates Principle 4/5.

## Trade-offs
- (+) No future migration of the core aggregate; write path is future-proof from day one.
- (+) MVP stays minimal (Firestore only); complexity is added exactly when justified.
- (−) From Growth onward, the read model is eventually consistent — the UI must tolerate ≤5s lag on
  newly created/updated Work Items in search results (optimistic UI + "just created" local echo).
- (−) Two-store operational footprint from Growth (Firestore + search) with a CDC pipeline to run.

## Consequences
- The outbox/event contract (ADR-007) is a hard prerequisite for the read model — build it first.
- Right-to-erasure (G6) must propagate deletes to Firestore **and** search **and** BigQuery
  **and** backups. This is a first-class requirement in the Data Lifecycle (Appendix D / Diagrams).
- Repositories expose a read interface that transparently routes queries to Firestore (MVP) or the
  search read model (Growth+), so feature code does not change when the read model is introduced.

## Migration Strategy
- MVP→Growth: stand up the search store, backfill from Firestore via a one-time replay of the event
  log / collection export, enable CDC, then switch Inbox query routing behind a feature flag.
- Growth→Scale: introduce the relational read model in parallel, dual-read behind a flag, cut over
  per query type. Fully reversible by flag.

## Implementation Notes
- CDC indexer is idempotent (keyed by `workItemId` + document version) — safe to replay.
- Search documents are denormalized projections (Work Item + Skill name + Visitor summary +
  custom fields) rebuilt from events; the projection schema is versioned (Appendix E).
- BigQuery datasets are region-scoped to honor residency (EU events → EU dataset).

## Future Evolution
- Vector search for semantic Work Item / knowledge retrieval (Ch. 19.15) attaches to the same CDC
  pipeline as an additional read model.

## Affected Chapters
3.19, 4.12, 9.27, 11.22–11.25, 17.27, 18.26.
