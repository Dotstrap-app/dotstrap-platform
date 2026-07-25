# ADR-007 — Transactional Outbox & Event Delivery

- Status: Accepted (ratified by ARB, 2026-07-24)
- Date: 2026-07-24
- Deciders: Architecture Review Board (Final Authority)
- Supersedes: Constitution Ch. 11.24 (implied atomic write + event emission)
- Related: ADR-002, ADR-003
- ARB Findings: H4 (High), G5/G7 (ARB-added) — Accept

---

## Purpose
Guarantee reliable, ordered, exactly-once-effective delivery of domain events so that the entire
event-driven platform (analytics, notifications, integrations, automation, search read model) is
correct and never silently lossy.

## Context
Ch. 11.24 implies a Firestore transaction spanning Work Item creation + Conversation update + Event
emission + Timeline entry. **Pub/Sub publication cannot participate in a Firestore transaction.** A
naive dual-write (write Firestore, then publish) can lose events (crash between the two) or duplicate
them (retry after partial success). The platform's analytics (Ch. 17), integrations (Ch. 12.20),
automation (Ch. 9.18), and the ADR-002 search read model all depend on reliable emission. Event
payload schemas were also never versioned (G5), and consumer idempotency was unspecified (G7).

## Problem Statement
How do we atomically persist a business state change AND its resulting domain events, then deliver
those events reliably and in order to many consumers, tolerating retries and partial failures?

## Decision
Adopt the **Transactional Outbox pattern** with Firestore-trigger relay and idempotent consumers.

### Write path (atomic)
1. Within a **single Firestore transaction**, the owning module writes: (a) the business aggregate
   change (e.g., Work Item), (b) any same-aggregate side effects (Timeline entry), and (c) one or
   more **outbox event documents** in an `outbox` subcollection/collection. The outbox write shares
   the transaction, so events and state commit atomically or not at all.

### Relay (Firestore trigger → Pub/Sub)
2. A **Cloud Function triggered on outbox document creation** publishes each event to Pub/Sub, then
   marks the outbox document `published`. The trigger is idempotent: republishing a still-unmarked
   document is safe because consumers dedupe on `eventId`.

### Delivery guarantees
3. **At-least-once** delivery from Pub/Sub; **exactly-once effect** achieved by **idempotent
   consumers** keyed on `eventId` (G7). Every consumer maintains a processed-event set (or uses
   natural idempotency) to drop duplicates.
4. **Ordering:** where order matters (e.g., Work Item status transitions), events use a Pub/Sub
   **ordering key** = `aggregateId`. Consumers that require order subscribe with ordering enabled.
5. **Dead-letter queues (DLQ):** each subscription has a DLQ + retry with exponential backoff
   (Ch. 12.12). DLQ contents are alertable and replayable.

### Event schema & versioning (G5)
6. Every event conforms to a **versioned envelope** (Appendix E):
   `{ eventId, eventName, eventVersion, occurredAt, aggregateType, aggregateId, regionId,
   organizationId, workspaceId, actor, payload, traceId }`.
7. Event payload schemas are registered in a **schema registry** (JSON Schema in-repo, validated in
   CI). Payload changes follow additive/backward-compatible rules; breaking changes introduce a new
   `eventVersion` and an ADR (Principle 12). Producers and consumers negotiate on `eventName` +
   `eventVersion`.

### Consumers of the outbox stream
Search read-model indexer (ADR-002), BigQuery analytics sink (ADR-002), Notification module,
Integration module, Automation engine (Ch. 9.18, with loop guards H5), Audit module.

## Alternatives Considered
1. **Naive dual-write (status quo implication).** Rejected: loses/duplicates events; corrupts every
   downstream system.
2. **Change Data Capture only (Firestore export → BigQuery).** Rejected as the primary mechanism:
   CDC of raw document diffs loses business-event semantics (the *why*), which integrations and
   automation need. (CDC is used as a supplementary bulk-backfill tool for ADR-002.)
3. **Event sourcing as the system of record.** Deferred: heavier model than needed; the outbox gives
   reliable events without making the event log the source of truth. Revisit at Scale for selected
   domains (Ch. 19.15).

## Trade-offs
- (+) Atomic state+event commit; no lost/duplicate-effect events; reliable backbone for all
  downstream systems.
- (+) Versioned events enable safe schema evolution and third-party integration contracts.
- (−) Extra write (outbox doc) per state change and a relay function to operate.
- (−) Eventually-consistent downstreams (search/analytics) — acceptable and already assumed (ADR-002).

## Consequences
- Ch. 11.24 rewritten to specify the outbox; Ch. 12.11–12.15 reference outbox + idempotent consumers
  and clarify idempotency covers consumption, not just HTTP writes (G7).
- Event Catalog (Appendix E) and Error Catalog (Appendix F) become governed artifacts.
- The relay function and DLQs are Tier-1 monitored components (Appendix J, Failure Matrix).

## Migration Strategy
None now. Adding a new event type = register schema + emit from the owning module. Adding a consumer
= new subscription; safe due to idempotency and versioned envelope.

## Implementation Notes
- Outbox documents carry `regionId`; relay publishes to region-scoped topics to honor residency
  (EU events → EU topics → EU BigQuery dataset).
- Relay marks published with the Pub/Sub `messageId` for traceability; unpublished/stale outbox docs
  are swept and retried by a scheduled reconciler (belt-and-suspenders).
- `traceId` propagates from the originating request for end-to-end tracing (Ch. 15.21).

## Future Evolution
- Selective event sourcing for high-audit domains; event replay tooling for rebuilding read models.

## Affected Chapters
9.18, 11.24, 12.11–12.15, 12.32, 17.2–17.5.
