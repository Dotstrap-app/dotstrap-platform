# Dotstrap Engineering Execution Plan — Phases 0–18

Version: 1.0
Status: Execution-Ready
Scope: Detailed, gated phase plan implementing the frozen Architecture Package. Each phase lists Goals,
Deliverables, Prerequisites, Dependencies, Acceptance Criteria, Risks, Testing, and Exit Criteria.
Nothing here modifies architecture; it sequences its construction.

Legend: teams per [execution-plan.md](execution-plan.md) §8. "AC" = Acceptance Criteria.

---

## Phase 0 — Development Environment

**Goals:** A reproducible dev + infra baseline for the global project and one region.

**Deliverables:**
- `dotstrap-infra` (R1) with `global` + one regional env (`eu`) as code.
- Global Firebase Auth project + identity Firestore; regional Firestore, Storage, Cloud Run, Pub/Sub,
  Secret Manager, Memorystore, API Gateway (ADR-001, ADR-003).
- Local dev via emulators; baseline CI (lint, build, unit).

**Prerequisites:** Approved Architecture Package.

**Dependencies:** None.

**AC:** `terraform`/IaC apply reproducibly stands up global + `eu`; CI green on empty repos;
emulator suite runs locally.

**Risks:** RK-7 (scope creep), RK-12 (secret handling) — enforce Secret Manager from day one.

**Testing:** Infra smoke tests; CI self-test.

**Exit Criteria:** Any engineer can provision the environment from zero; CI pipeline operational.

---

## Phase 1 — Repository Bootstrap + Platform Substrate

**Goals:** Establish the load-bearing platform substrate so every later module inherits correct shape
(Principles 1, 5, 6, 7, 15).

**Deliverables:**
- `dotstrap-core` (R4) with `platform/`: tenant-scoped repository layer, transactional outbox +
  Firestore-trigger relay, Pub/Sub event bus (region-scoped topics + DLQs), tenancy guard,
  observability (structured logs, traces, metrics with reqId/traceId/regionId/workspaceId).
- `dotstrap-contracts` (R2): OpenAPI contracts, versioned event envelope + JSON-Schema registry,
  Error Catalog (ADR-007, Appendix E/F).
- Import-boundary lint enabled (no direct datastore access; interface-only cross-module calls).

**Prerequisites:** Phase 0 exit.

**Dependencies:** Phase 0.

**AC:** A demo write commits business doc + outbox event atomically; relay publishes to Pub/Sub;
an idempotent consumer dedupes on `eventId`; schema-registry validation runs in CI.

**Risks:** RK-4 (outbox correctness), RK-8 (boundary erosion).

**Testing:** Outbox atomicity tests; idempotent-consumer replay tests; contract/schema compatibility
checks; import-boundary lint gate.

**Exit Criteria (M0 contributor):** Substrate operational; contracts + registry live; lint gates green.

---

## Phase 2 — Design System

**Goals:** Shared design **tokens** (not components, per H2) and app shells with a11y gates.

**Deliverables:**
- `dotstrap-design-tokens` (R3): Tokens Studio → Style Dictionary → CSS/TS + Dart outputs.
- `dotstrap-web` (R7) shell (marketing) and `dotstrap-app` (R8) shell (Flutter, HTML renderer default).
- a11y automation wired; Lighthouse budget config (Appendix I).

**Prerequisites:** Phase 1 exit.

**Dependencies:** Phase 1 (contracts); parallel to Phases 3–6.

**AC:** Tokens generate platform outputs from one source; web + app shells build; a11y + Lighthouse
gates run in CI.

**Risks:** RK-6 (a11y/SEO); enforce HTML renderer + Next.js SSR path early.

**Testing:** Token build verification; a11y smoke; Lighthouse baseline.

**Exit Criteria:** Both shells deployable; tokens consumed by both; a11y gate active.

---

## Phase 3 — Authentication

**Goals:** Global identity anchor + short-lived platform JWT + audit trail (ADR-001, Principle 8).

**Deliverables:**
- Firebase Auth (global) integration; platform JWT minting (`sub`, `activeWorkspaceId`, `activeOrgId`,
  `regionId`, permission claims; ≤15m TTL).
- JWT signing keys in Secret Manager with 90-day rotation (M5).
- Audit module (append-only) capturing security-sensitive actions.

**Prerequisites:** Phase 1 exit.

**Dependencies:** Phase 1.

**AC:** User authenticates against the global anchor; JWT minted with correct claims and TTL; rotation
is non-disruptive; auth events audited.

**Risks:** RK-12 (secret/rotation), RK-1 precursor (claims correctness).

**Testing:** Token lifecycle tests; rotation test (overlapping validity); audit-write tests;
secret-scanning gate.

**Exit Criteria:** Global auth works end-to-end; audit trail live; secrets rotating.

---

## Phase 4 — Identity

**Goals:** Membership resolution + region routing (ADR-001, M2).

**Deliverables:**
- Identity module: global membership index (UID → {workspaceId, regionId, role}); workspace switching
  re-mints JWT and re-pins region.
- API Gateway region resolution from JWT `regionId`.
- RBAC permission claims; sensitive-op server-side re-verification (M2).

**Prerequisites:** Phase 3 exit.

**Dependencies:** Phase 3.

**AC:** A multi-workspace user lists memberships, switches workspace, and is routed to the correct
region; sensitive ops re-verify.

**Risks:** RK-1 (isolation), RK-3 precursor (region correctness).

**Testing:** Membership resolution tests; region-routing tests; permission-claim + re-verify tests.

**Exit Criteria:** Identity + region routing operational; RBAC enforced.

---

## Phase 5 — Organization

**Goals:** Organization aggregate + subscription linkage (Appendix B/C).

**Deliverables:** Organization module (org lifecycle, plan association), events (`SubscriptionUpgraded`,
consumes `InvoicePaid`), tenant-scoped repository.

**Prerequisites:** Phase 4 exit.

**Dependencies:** Phase 4.

**AC:** Org create/read/update via repository with `regionId`+`organizationId` injected; events emit
via outbox.

**Risks:** RK-8 (boundaries).

**Testing:** Unit + repository tenancy tests; outbox event tests.

**Exit Criteria:** Organization module complete with published interface + events.

---

## Phase 6 — Workspace

**Goals:** Tenant boundary established and **enforced** (H3).

**Deliverables:** Workspace module; `workspaceId` on every operational doc; **cross-tenant isolation CI
gate** (required); Firestore Security Rules as defense-in-depth.

**Prerequisites:** Phase 5 exit.

**Dependencies:** Phase 5.

**AC:** All workspace data access flows through the tenant-scoped repository; isolation tests prove no
cross-tenant read/write; direct datastore access is lint-blocked.

**Risks:** RK-1 (tenant isolation — Critical).

**Testing:** **Mandatory** cross-tenant leak tests (build fails on any leak); rules tests.

**Exit Criteria (M1):** Tenant isolation gate green; workspace switching + region pinning verified.

---

## Phase 7 — Profile

**Goals:** Profile domain + public Profile SSR (ADR-006).

**Deliverables:**
- Profile module (public presence config) in `dotstrap-core`.
- Public Profile page rendered by `dotstrap-web` (Next.js SSR/ISR) with JSON-LD, semantic HTML,
  OpenGraph, canonical URLs.
- PII classification + residency pinning for profile/visitor data (Appendix D).

**Prerequisites:** Phase 6 exit; Phase 2 tokens.

**Dependencies:** Phases 6, 2.

**AC:** Published profile renders server-side; meets Lighthouse ≥95 + WCAG AA (Appendix I); profile
data owned solely by Profile module.

**Risks:** RK-6 (a11y/SEO).

**Testing:** SSR render tests; a11y + Lighthouse gates; PII-classification checks.

**Exit Criteria:** Public Profile live (without live chat yet); performance/a11y budgets met.

---

## Phase 8 — Conversation Engine

**Goals:** Anonymous public conversation surface with **launch-blocking** abuse controls (ADR-005).

**Deliverables:**
- `conversation-engine` (R6) service (`min-instances ≥ 1`).
- Session/profile token+message budgets; sliding-window rate limits (IP+fingerprint+session);
  per-profile cost circuit breaker; anomaly-triggered bot challenge; degradation ladder.
- Prompt-injection/content sanitization; abuse events (`AiBudgetExceeded`, `AbuseChallengeIssued`,
  `CostBreakerTripped`). AI calls a **mocked** gateway (real gateway in Phase 9).

**Prerequisites:** Phase 7 exit.

**Dependencies:** Phase 7; consumes Phase 9 for real inference.

**AC:** Anonymous visitor chats via the embedded widget; budgets/rate limits/breaker enforced;
legitimate first message is never challenged; degradation preserves capture-contact.

**Risks:** RK-2 (cost blowout — launch-blocking), RK-10 (cold starts).

**Testing:** Abuse/load tests (budget, rate limit, breaker); injection-sanitization tests;
degradation-ladder tests.

**Exit Criteria (M2):** Metered anonymous chat live; abuse controls verified under load.

---

## Phase 9 — AI Gateway

**Goals:** Residency-first provider routing as the sole enforcement point (ADR-004).

**Deliverables:**
- `ai-gateway` (R5) service (`min-instances ≥ 1`).
- Per-region provider allowlist (`{regionId, provider, endpointRegion, capabilities, retentionMode,
  dpaRef, enabled, version}`); HARD residency + policy filter before cost/latency; no cross-region
  content fallback; failover within permitted pool.
- Token/cost budgets + cost circuit breaker (ADR-005); zero/limited-retention provider modes;
  full provenance logging.

**Prerequisites:** Phase 8 exit.

**Dependencies:** Phase 8.

**AC:** Every inference filtered to region-permitted providers first; provenance logged; no content
crosses a residency boundary; a region without a permitted provider cannot serve inference.

**Risks:** RK-3 (residency — Critical), RK-9 (allowlist gap).

**Testing:** Residency-routing tests (no cross-region content); allowlist-filter tests; budget/breaker
tests; provenance-log assertions.

**Exit Criteria (M3):** Real inference live and residency-compliant; `conversation-engine` switched
from mock to real gateway.

---

## Phase 10 — Skill Engine

**Goals:** Conversation qualification producing structured output (Appendix B).

**Deliverables:**
- Skill module (capabilities, qualification rules); prompt lifecycle + AI evaluation harness with
  golden datasets (G4); versioned prompts/skills.

**Prerequisites:** Phase 9 exit.

**Dependencies:** Phase 9.

**AC:** A skill qualifies a conversation and emits structured, validated output; a prompt/skill is
promoted only after meeting/beating the evaluation baseline.

**Risks:** RK-2 (cost via prompts), RK-7 (scope).

**Testing:** Golden-dataset evaluation gate; qualification-accuracy tests; versioning tests.

**Exit Criteria:** Skills qualify conversations; eval gate enforced before promotion.

---

## Phase 11 — Work Item Engine

**Goals:** The system of record — Work Item + Task — with reliable events (ADR-002, ADR-007). Longest
pole on the critical path.

**Deliverables:**
- Work Item module (aggregate root) + Task module; Timeline (append-only); operational↔lifecycle state
  mapping (M4, Diagrams §2.4).
- Conversation → Work Item creation; outbox events (`WorkItemCreated/Assigned/Completed`); automation
  loop guards (max depth, per-item window counter, cycle detection, DLQ) (H5).

**Prerequisites:** Phase 10 exit; Phase 8 conversation output.

**Dependencies:** Phases 10, 8; substrate from Phase 1.

**AC:** A completed conversation creates a valid Work Item atomically with its events; only valid
operational/lifecycle state combinations are permitted; automation cannot run away.

**Risks:** RK-4 (event delivery), RK-8 (boundaries).

**Testing:** Atomic write+event tests; state-mapping tests; loop-guard tests; idempotent-consumer tests.

**Exit Criteria:** Work Items created and evolving reliably; events flowing to consumers.

---

## Phase 12 — Inbox

**Goals:** Operator Inbox on Firestore native queries (ADR-002 MVP).

**Deliverables:** Inbox in `dotstrap-app` (Flutter): list/filter by status/priority/assignee via the
fixed composite-index set; Work Item detail (tasks, timeline).

**Prerequisites:** Phase 11 exit.

**Dependencies:** Phase 11.

**AC:** Operator views/filters Work Items and opens details; queries use only the approved MVP index
set (no free-text search yet).

**Risks:** RK-5 precursor (query limits — accepted at MVP).

**Testing:** Inbox query tests; E2E golden flow (Profile → Conversation → Skill → Work Item → Inbox).

**Exit Criteria (M4):** MVP golden flow green end-to-end.

---

## Phase 13 — Notifications

**Goals:** Event-driven multi-channel notification (Appendix C).

**Deliverables:** Notification module consuming Work Item/Conversation events via outbox; idempotent
delivery; `NotificationSent` events.

**Prerequisites:** Phase 11 exit.

**Dependencies:** Phase 11 (events).

**AC:** Relevant events produce notifications exactly once (idempotent); failures go to DLQ + alert.

**Risks:** RK-4 (duplicate delivery).

**Testing:** Idempotency + replay tests; DLQ handling tests.

**Exit Criteria:** Notifications delivered reliably from events.

---

## Phase 14 — Analytics + Search Read Model

**Goals:** Analytics warehouse + Growth search read model (ADR-002).

**Deliverables:**
- Analytics module (aggregates) + BigQuery sink via region-scoped Pub/Sub subscriptions (residency).
- Search-Indexer + managed search store (Typesense/Algolia); outbox → indexer; ≤5s lag; backfill via
  replay; Inbox search routing behind a feature flag with Firestore fallback.
- Right-to-erasure cascade to search + BigQuery + backups (G6).

**Prerequisites:** Phase 11 exit.

**Dependencies:** Phase 11 (events).

**AC:** Search-powered Inbox queries return within ≤5s lag; erasure propagates to all derived stores;
BigQuery datasets are region-scoped.

**Risks:** RK-5 (search lag), RK-7 (scope: no relational store).

**Testing:** Indexer idempotency/backfill tests; lag SLO tests; erasure-cascade tests; residency
dataset checks.

**Exit Criteria:** Search read model live with fallback; warehouse populated; erasure verified.

---

## Phase 15 — Billing

**Goals:** Subscriptions, plans, quotas (Appendix B). Has schedule float (depends only on Workspace).

**Deliverables:** Billing module; plan quotas enforced; `InvoicePaid`/`SubscriptionUpgraded` events;
per-workspace cost tagging (M7).

**Prerequisites:** Phase 6 exit (may start earlier if capacity allows).

**Dependencies:** Phase 6.

**AC:** Plan limits enforced; billing events flow; cost tags present on resources.

**Risks:** RK-7 (scope: FinOps showback deferred to Growth).

**Testing:** Quota-enforcement tests; billing-event tests.

**Exit Criteria:** Billing operational; quotas enforced.

---

## Phase 16 — Integrations

**Goals:** External systems via signed webhooks (Appendix H).

**Deliverables:** Integration module consuming Work Item/Conversation events; outbound signed webhooks
with replay protection; `IntegrationDispatched` events.

**Prerequisites:** Phase 11 exit.

**Dependencies:** Phase 11 (events).

**AC:** Configured integrations dispatch on events; payloads signed; replay protection verified;
API/webhook-only (no in-runtime plugins — deferred to Platform).

**Risks:** RK-7 (scope: no plugin runtime).

**Testing:** Webhook signature + replay tests; consumer idempotency tests.

**Exit Criteria (M5):** Integrations dispatch reliably and securely.

---

## Phase 17 — Production Hardening

**Goals:** Meet reliability, security, and operability bars for launch (H9, G3, ADR-005/004).

**Deliverables:**
- SLOs/SLIs + dashboards; error-budget policy wired (G3); canary + automated rollback per deployable.
- DR: PITR + backups verified via **real restore test** meeting RTO/RPO tiers (H9); quarterly cadence.
- Threat-model review + pen test; secret-rotation verified; abuse + residency re-verified under load.
- Runbooks for Tier-1/Tier-2; on-call; additional regions (`in`, `us`) provisioned from same modules.

**Prerequisites:** Phases 12–16 exit.

**Dependencies:** Phases 12–16.

**AC:** Production Readiness Checklist ([execution-plan.md](execution-plan.md#20-production-readiness-checklist))
fully green.

**Risks:** RK-11 (DR unverified), RK-1/2/3 (re-verify controls), RK-10 (cold starts).

**Testing:** DR restore test; load + chaos tests; security/pen test; SLO validation; full E2E + perf.

**Exit Criteria (M6):** All checklist items ✅; Go/No-Go reaffirmed → GO.

---

## Phase 18 — Public Launch

**Goals:** Staged, reversible public rollout with steady SLOs.

**Deliverables:** Staged GA per [execution-plan.md](execution-plan.md#19-release-plan)
(`eu` → `us` → `in`), each region gated on ≥1 permitted AI provider; marketing launch; live monitoring.

**Prerequisites:** Phase 17 exit (M6).

**Dependencies:** Phase 17.

**AC:** Each region enabled only after passing regional readiness; SLOs steady over the soak window;
rollback/flags verified live.

**Risks:** RK-2 (launch cost), RK-9 (region provider gap), RK-11 (reliability at scale).

**Testing:** Production canary validation; soak monitoring; incident-response drill.

**Exit Criteria (M7):** All target regions live; SLOs steady; error budget healthy; launch complete.

---

## Phase Gate Summary

```mermaid
graph LR
    P0 --> P1 --> P2
    P1 --> P3 --> P4 --> P5 --> P6 --> P7 --> P8 --> P9 --> P10 --> P11 --> P12
    P11 --> P13
    P11 --> P14
    P6 --> P15
    P11 --> P16
    P12 --> P17
    P13 --> P17
    P14 --> P17
    P15 --> P17
    P16 --> P17
    P17 --> P18
```

No phase begins until its prerequisites are met and the prior phase's Exit Criteria are signed off.
Launch-blocking gates (must be complete before public inference / launch): Phase 6 tenant isolation,
Phase 8 abuse controls, Phase 9 residency routing, Phase 17 production-readiness checklist.
