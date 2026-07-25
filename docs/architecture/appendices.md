# Dotstrap Architecture — Appendices A–L

Version: 1.0
Status: Implementation-Ready. Binding reference material supporting the Constitution, the seven ADRs,
and the implementation diagrams. Where an appendix and the Constitution disagree, the precedence order
in [README.md](README.md) governs (ARB Verdict → ADRs → Amendments → Constitution → Review Report).

---

## Appendix A — Architecture Decision Log

| ADR | Title | Status | Resolves | Chapters Affected |
|---|---|---|---|---|
| [ADR-001](adr/ADR-001-identity-and-region-model.md) | Identity & Region Model | Accepted | C1, H1 | 4, 6, 9, 13 |
| [ADR-002](adr/ADR-002-data-platform-and-read-model.md) | Data Platform & Read Model | Accepted | C2, H6, M3 | 5, 7, 11, 14 |
| [ADR-003](adr/ADR-003-service-topology.md) | Service Topology | Accepted | C3, H4 | 3, 8, 17 |
| [ADR-004](adr/ADR-004-ai-residency-and-provider-routing.md) | AI Residency & Provider Routing | Accepted | C4, H2 | 10, 12, 13 |
| [ADR-005](adr/ADR-005-anonymous-ai-abuse-protection.md) | Anonymous AI Abuse Protection | Accepted | C5, H7 | 10, 13, 15 |
| [ADR-006](adr/ADR-006-public-profile-rendering.md) | Public Profile Rendering | Accepted | H8 (mod) | 3, 18 |
| [ADR-007](adr/ADR-007-transactional-outbox-and-event-delivery.md) | Transactional Outbox & Event Delivery | Accepted | H5, G5, G7 | 7, 11, 14 |

Decision status values: Proposed → Accepted → Superseded → Deprecated. Any change to an accepted ADR
requires a new ADR that supersedes it (Principle 12).

---

## Appendix B — Bounded Contexts

| Context | Type | Owning Service | Core Responsibility | Key Aggregates |
|---|---|---|---|---|
| Identity | Global | dotstrap-core (Identity Module) + Firebase Auth | Authentication anchor, membership resolution, claims | User, Membership |
| Organization & Billing | Regional | dotstrap-core | Org lifecycle, plans, invoices | Organization, Subscription |
| Workspace | Regional | dotstrap-core | Tenant boundary, settings | Workspace |
| Profile | Regional | dotstrap-core | Public presence config | Profile |
| Skill | Regional | dotstrap-core | Conversation capabilities, qualification rules | Skill |
| Conversation | Regional/Edge | conversation-engine + dotstrap-core | Anonymous & authed dialogue, intent capture | Conversation, Message |
| Work Item ⭐ | Regional | dotstrap-core | System of record for structured work | WorkItem, Task, Timeline |
| Notification | Regional | dotstrap-core | Multi-channel delivery | Notification |
| Analytics | Regional | dotstrap-core | Aggregates, insights | AnalyticsAggregate |
| Integration | Regional | dotstrap-core | External systems, webhooks | Integration |
| Audit | Regional | dotstrap-core | Immutable security/audit trail | AuditRecord |
| AI Gateway | Edge | ai-gateway | Provider abstraction, residency routing | (stateless) |

---

## Appendix C — Domain Ownership Matrix

| Domain | Owning Module | Writes | Reads (via interface) | Emits Events | Consumes Events |
|---|---|---|---|---|---|
| User/Membership | Identity | Yes | all | LoginSucceeded, RoleUpdated | — |
| Organization | Organization | Yes | Billing | SubscriptionUpgraded | InvoicePaid |
| Workspace | Workspace | Yes | all | WorkspaceCreated | — |
| Profile | Profile | Yes | Marketing SSR | ProfilePublished | — |
| Skill | Skill | Yes | Conversation | SkillUpdated | — |
| Conversation | Conversation | Yes | Work Item | ConversationStarted/Completed | — |
| Work Item | Work Item | Yes | Notification, Analytics, Integration | WorkItemCreated/Assigned/Completed | ConversationCompleted |
| Notification | Notification | Yes | — | NotificationSent | WorkItem*, Conversation* |
| Analytics | Analytics | Yes (aggregates) | — | — | all business events |
| Integration | Integration | Yes | — | IntegrationDispatched | WorkItem*, Conversation* |
| Audit | Audit | Yes (append-only) | — | — | all security events |

Rule: exactly one module writes each domain. All other access is read-only through published interfaces
(Principle 6). No module reads another module's Firestore collections directly.

---

## Appendix D — Data Ownership & Classification

### D.1 Data Residency Placement

| Data | Classification | Location | Rationale |
|---|---|---|---|
| UID, primary email, auth providers, MFA | Identity (low) | Global | Identity anchor (ADR-001) |
| Membership pointers (userId→workspace,region,role) | Identity (low) | Global | Cross-region routing |
| Visitor PII (name, email, phone, company) | PII / regulated | Regional | Residency (ADR-001/004) |
| Conversation content, Messages | PII / regulated | Regional | Residency |
| Attachments | PII / regulated | Regional (Cloud Storage) | Residency |
| Work Items, Tasks, Timeline | Operational | Regional | Tenant data |
| Analytics aggregates | Operational (de-identified) | Regional + BigQuery (regional dataset) | Residency preserved |
| Search read model | Derived | Regional | Must honor erasure (G6) |
| Backups | Derived | Regional | Residency preserved |

### D.2 Consent States

`NoConsent → Consented(purpose, version, timestamp) → Withdrawn | Expired → re-consent` (see
[diagrams.md](diagrams.md) §6.3). Withdrawal triggers data minimization/erasure per Appendix D.1 and G6.

### D.3 Right-to-Erasure Cascade

Erasure propagates: Firestore (soft-delete → purge) → Search read model (tombstone by eventId) →
BigQuery (delete/anonymize partitions) → Backups (crypto-shred on rotation). An audit record is written
on completion (G6).

---

## Appendix E — Event Catalog

### E.1 Versioned Event Envelope (G5/G7)

```json
{
  "eventId": "uuid",
  "eventName": "WorkItemCreated",
  "eventVersion": 1,
  "occurredAt": "RFC3339",
  "regionId": "eu",
  "workspaceId": "ws_...",
  "aggregateId": "wi_...",
  "aggregateType": "WorkItem",
  "traceId": "...",
  "producer": "dotstrap-core@<sha>",
  "schemaRef": "registry://workitem.created/1",
  "payload": { }
}
```

### E.2 Core Event Catalog (excerpt)

| Event | Version | Producer | Ordering Key | Primary Consumers |
|---|---|---|---|---|
| ConversationStarted | 1 | conversation-engine | conversationId | Analytics, Audit |
| ConversationCompleted | 1 | conversation-engine | conversationId | Work Item, Analytics |
| WorkItemCreated | 1 | Work Item | workItemId | Search, Notification, Analytics, Integration |
| WorkItemAssigned | 1 | Work Item | workItemId | Notification, Analytics |
| WorkItemCompleted | 1 | Work Item | workItemId | Analytics, Integration |
| ModelSelected | 1 | ai-gateway | requestId | Analytics, Audit |
| AiBudgetExceeded | 1 | ai-gateway | sessionId | Notification, Audit |
| CostBreakerTripped | 1 | ai-gateway | regionId | Notification, Audit |
| AbuseChallengeIssued | 1 | conversation-engine | sessionId | Audit |
| RoleUpdated | 1 | Identity | userId | Audit |
| InvoicePaid | 1 | Billing | organizationId | Organization, Audit |

Delivery guarantees: at-least-once, idempotent consumers keyed on `eventId`, per-aggregate ordering,
DLQ on repeated failure (ADR-007).

---

## Appendix F — Error Catalog

| Code | Category | HTTP | Meaning | Client Action |
|---|---|---|---|---|
| DS-AUTH-001 | Auth | 401 | Invalid/expired token | Re-authenticate |
| DS-AUTH-002 | Auth | 403 | Insufficient permission | Contact admin |
| DS-TEN-001 | Tenancy | 403 | Cross-tenant access denied | None (security) |
| DS-REGION-001 | Routing | 409 | Region mismatch for resource | Retry via correct region |
| DS-AI-001 | AI | 429 | AI budget exceeded (ADR-005) | Retry later / capture contact |
| DS-AI-002 | AI | 503 | No permitted provider in region | Escalate / degrade |
| DS-AI-003 | AI | 402 | Cost breaker tripped | Wait; auto-recovers |
| DS-ABUSE-001 | Abuse | 429 | Rate limit exceeded | Backoff |
| DS-ABUSE-002 | Abuse | 200 | Bot challenge required | Complete challenge |
| DS-VAL-001 | Validation | 400 | Payload failed schema | Fix request |
| DS-EVT-001 | Events | 500 | Outbox publish failed (internal) | Auto-retried |
| DS-RATE-001 | Quota | 429 | Plan quota exceeded | Upgrade plan |

---

## Appendix G — Engineering Principles

The twenty binding principles are maintained in [engineering-principles.md](engineering-principles.md)
and are incorporated here by reference. They are ordered by precedence; earlier principles win when two
conflict.

---

## Appendix H — Security Standards

- **Authentication:** Firebase Auth (global anchor), MFA available; platform JWT ≤15 min TTL (ADR-001).
- **Authorization:** RBAC with permission claims; sensitive operations re-verified server-side (M2).
- **Tenant isolation:** mandatory tenant-scoped repository + Firestore rules + CI isolation tests (H3).
- **Secrets:** Secret Manager only; no secrets in code/config; **90-day rotation** (M5).
- **Transport & storage:** TLS 1.3 in transit; encryption at rest (Google-managed, CMEK at Enterprise).
- **AI data protection:** residency-first routing; no cross-region content fallback (ADR-004).
- **Abuse protection:** layered budgets, rate limits, circuit breaker, bot challenge (ADR-005).
- **Audit:** immutable append-only audit trail for security-sensitive actions.
- **Supply chain:** dependency pinning + vulnerability scanning at MVP; **SBOM generation deferred to
  Growth** (M1, DEFER).
- **Webhooks:** signed payloads, replay protection.

---

## Appendix I — Performance Budgets

| Surface | Metric | Target |
|---|---|---|
| Public Profile (Next.js SSR) | Lighthouse Performance | ≥ 95 |
| Public Profile | Largest Contentful Paint | ≤ 2.0 s |
| Public Profile | Accessibility | ≥ 95 (WCAG 2.1 AA) |
| Authenticated app (Flutter) | Time to interactive (web) | ≤ 3.0 s |
| API (read) | P95 latency | < 300 ms |
| API (write) | P95 latency | < 500 ms |
| Search read model | Index lag | ≤ 5 s |
| AI first token (interactive) | P95 | ≤ 2.0 s |
| Event delivery | Outbox → consumer | ≤ 5 s |

---

## Appendix J — Operational Standards

### J.1 Reliability Tiers (H9)

See [diagrams.md](diagrams.md) §8.2. Tier-1 RPO ≤15 min / RTO ≤1 h; Tier-2 ≤1 h / ≤4 h; Tier-3 ≤24 h / ≤24 h.

### J.2 SLOs

| SLI | SLO |
|---|---|
| Availability (Tier-1) | 99.9% |
| API success rate | 99.95% |
| API P95 latency (read) | < 300 ms |
| Event lag (P95) | < 5 s |
| AI request success (within permitted pool) | 99.5% |

### J.3 Error Budget Policy (G3)

Each service has error budget = `1 − SLO`. When a service exhausts its budget in the trailing window,
non-critical releases to that service are frozen until the budget recovers; only reliability and security
fixes ship. Reviewed at operational review cadence.

### J.4 FinOps (M7)

Cost attribution tags on all resources (regionId, workspaceId tier, service). Per-region AI spend
dashboards and budget alerts at MVP; **full showback/chargeback deferred to Growth** (M7, ACCEPT-w/-mod).

### J.5 Runbook Structure

Each Tier-1/Tier-2 service ships a runbook: symptoms → dashboards → diagnosis steps → mitigations →
escalation → rollback. Alerts link to runbooks (see [diagrams.md](diagrams.md) §9.2).

---

## Appendix K — Implementation Roadmap

| Phase | Stage | Scope | Key ADRs / Gates |
|---|---|---|---|
| Phase 0 | Foundation | Global identity anchor, regional project template, tenant-scoped repository, CI isolation tests, outbox skeleton | ADR-001, ADR-007, H3 |
| Phase 1 | MVP | dotstrap-core modular monolith + conversation-engine + ai-gateway; Firestore system of record; anonymous abuse protection; public Profile SSR | ADR-003, ADR-004, ADR-005, ADR-006 |
| Phase 2 | Growth | Managed search read model via CDC/outbox; SBOM; FinOps showback; custom-field indexing groundwork | ADR-002 (search), M1, M7, H6 |
| Phase 3 | Scale | Relational read model (Cloud SQL/AlloyDB); Elasticsearch; further service extraction as criteria met | ADR-002 (relational), ADR-003 |
| Phase 4 | Enterprise | Custom IdP federation (SAML/SCIM), CMEK, custom-field query, advanced residency controls | ADR-001 (federation), H6 |
| Phase 5 | Platform | Plugin/extension runtime | (future ADR) |

Deferred items (not in current scope): relational store at MVP, full microservices, custom-field query
before Enterprise, plugin runtime before Platform, custom IdP before Enterprise (per ARB REJECT/DEFER).

---

## Appendix L — Glossary

| Term | Definition |
|---|---|
| Work Item | The system-of-record aggregate representing a unit of structured work. |
| Identity Anchor | Single global Firebase Auth project holding the canonical UID (ADR-001). |
| Region Shard | A regional GCP project holding a tenant's business/PII data. |
| Tenant-Scoped Repository | Mandatory persistence layer that injects regionId + workspaceId on every access (H3). |
| Read Model | A query-optimized projection (search/relational) derived from events (CQRS, ADR-002). |
| Transactional Outbox | Pattern where business writes and event records commit atomically, then relay to Pub/Sub (ADR-007). |
| AI Gateway | Stateless service abstracting AI providers and enforcing residency-first routing (ADR-004). |
| Conversation Engine | Edge service serving the anonymous/public conversation surface (ADR-005). |
| Degradation Ladder | Ordered fallback: cheaper model → cached → human-handoff/capture-contact → soft block (ADR-005). |
| Error Budget | `1 − SLO`; governs release freezes when exhausted (G3). |
| Provenance Log | Record of which provider/region/prompt version served an AI response (ADR-004). |
| Bounded Context | A domain boundary owning specific aggregates and their invariants (Appendix B). |
| Stage | Maturity level: MVP → Growth → Scale → Enterprise → Platform. |
