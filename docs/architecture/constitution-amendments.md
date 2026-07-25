# Constitution Amendments

Version: 1.0
Status: Approved — apply to `Dotstrap.md`
Authority: ARB Reconciliation Verdict (2026-07-24)

This document specifies the **exact edits** to apply to the Engineering Constitution. Each amendment
preserves chapter numbering, formatting, terminology, and writing style. It **adds or replaces**
specific statements to remove contradictions and resolve ambiguities. No existing content is removed
unless directly replaced by an approved decision. Every amendment cites its ADR/finding.

Notation:
- **REPLACE** — substitute the quoted current intent with the new text.
- **ADD** — insert new text into the section.
- **CLARIFY** — refine wording without changing intent.

---

## Chapter 3 — System Architecture

### 3.16 Firebase Architecture — REPLACE (ADR-001, C1)
Current intent: three production regions each with their own Firestore, Storage, Functions,
Cloud Run, **Authentication**, Analytics.
New text:
> Authentication is a **single global Firebase project** (`dotstrap-prod-global`) that serves as the
> platform identity anchor. Firestore, Storage, Cloud Functions, and Cloud Run are deployed
> **per region** (`asia-south1`, `europe-west3`, `us-central1`). Business/operational data —
> including all PII and conversation content — resides in the regional projects. Identity records
> (UID, email, linked providers, MFA) and the global membership index reside in the global project.

### 3.17 Multi-Region Strategy — CLARIFY (ADR-001)
> Users authenticate once against the global identity anchor. The `regionId` on each Workspace
> determines where that workspace's operational data is stored and processed. A single user may hold
> memberships in workspaces across multiple regions; each request is routed to the workspace's region
> using the `regionId` claim in the session token. Business data never crosses regional boundaries.

### 3.19 Search Architecture — REPLACE (ADR-002, H7)
> Search is served by a dedicated **operational read model** — **Typesense/Algolia** at MVP–Growth
> scale, **Elasticsearch** at Scale — fed from Firestore via the **transactional outbox → Pub/Sub →
> indexer** pipeline (ADR-007). The read model is **eventually consistent** (target lag ≤ 5 seconds).
> Firestore remains the system of record; search indexes are derived, versioned projections. Search
> is never served from Firestore composite indexes for multi-field or full-text queries.

### 3.24 Disaster Recovery — ADD (H9)
> Recovery objectives are quantified per service tier:
> - **Tier-1** (Identity, Work Item, Conversation, AI Gateway): **RPO ≤ 15 min, RTO ≤ 1 hour.**
> - **Tier-2** (Notification, Analytics, Search read model, Integration): **RPO ≤ 1 hour,
>   RTO ≤ 4 hours.**
> Backups are region-resident. Restore procedures are tested quarterly (see Appendix J / Failure
> Mode Matrix).

---

## Chapter 4 — Technology Stack

### 4.12 Backend / Database — REPLACE (ADR-002, C2)
> **Firestore is the system of record** for operational aggregates. A dedicated **search/read-model
> store** (Typesense/Algolia → Elasticsearch) serves Work Item query, filter, and full-text search
> workloads from Growth Stage onward, fed by the transactional outbox (ADR-007). **BigQuery** is the
> analytical warehouse. A relational read model (**Cloud SQL / AlloyDB PostgreSQL**) may be
> introduced at Scale for complex custom-field querying and reporting. "No SQL until justified"
> remains the principle; ADR-002 documents the justification and phasing.

### 4.14–4.15 Repository / Package Strategy — CLARIFY (H2)
> The `design_system` package shares **design tokens only** (colors, typography, spacing, radius,
> elevation, motion, breakpoints) as platform-neutral definitions generated from Figma via
> **Tokens Studio + Style Dictionary**. UI **components are implemented separately** in Next.js
> (React/TS) and Flutter (Dart) against those tokens. Dart and TypeScript component code is never
> shared.

### 4.27 Firebase Projects — CLARIFY (ADR-001)
> In addition to the regional data/compute projects (`dotstrap-{env}-{in,eu,us}`), a **global
> identity project** exists per environment (`dotstrap-{env}-global`) hosting Firebase
> Authentication and the global membership index. Auth is never regionalized; only business data is.

### 4.30 Package Policy — ADD (M1, deferred note)
> From Growth Stage, CI generates a **Software Bill of Materials (SBOM)** for every build and gates on
> critical vulnerabilities. (Recorded now; implemented at Growth per ARB.)

---

## Chapter 5 — UX & Design System

### 5.26 Public Profile Design — ADD (ADR-006, H1)
> The public Profile page (`dotstrap.com/username`) is **server-rendered by Next.js** for SEO,
> first-paint, and accessibility. Profile metadata renders as semantic HTML with JSON-LD structured
> data; the AI Front Desk conversation is embedded as a progressively-enhanced component calling the
> `conversation-engine` under anonymous abuse controls (ADR-005). It inherits the marketing site's
> performance budgets (Appendix I).

### 5.31 Design Tokens — CLARIFY (H2, L1)
> Tokens are generated from Figma using **Tokens Studio** and compiled with **Style Dictionary** into
> platform outputs (CSS/TS for Next.js, Dart for Flutter). Tokens are the single shared source of
> truth; components are not shared code.

---

## Chapter 6 — Domain Model

### 6.8 Visitor — ADD (M6)
> The `consent` attribute is governed by a **consent lifecycle**: capture (with purpose + timestamp +
> version), withdrawal, expiry, and re-consent. Consent state is auditable and propagates to all
> derived stores. Withdrawal triggers data-minimization and, on request, erasure (Appendix D).

### 6.23 Domain Invariants — CLARIFY (ADR-001)
> Invariant #6 ("A User must authenticate before accessing a Workspace") is satisfied by the global
> identity anchor: authentication is global; workspace access is authorized per membership and pinned
> to the workspace's `regionId`.

---

## Chapter 7 — Identity & Multi-Tenancy

### 7.9 Tenant Isolation — REPLACE (H3)
> Every operational document contains `regionId`, `organizationId`, and `workspaceId`. Tenant scoping
> is **enforced in code**: all persistence flows through a **tenant-scoped repository layer** that
> injects these keys on every read and write. Direct datastore access outside the repository layer is
> prohibited and blocked by import-boundary lint. **Automated cross-tenant isolation tests** run in CI
> as a required security gate. Firestore Security Rules provide defense-in-depth, not the sole control.

### 7.12 Workspace Resolution — CLARIFY (ADR-001)
> After global authentication, the Identity module resolves memberships from the global membership
> index (UID → {workspaceId, regionId, role}) and mints a **workspace-scoped session JWT** carrying
> `activeWorkspaceId`, `activeOrgId`, `regionId`, and cached permission claims. Switching workspaces
> re-mints the JWT and re-pins the region.

### 7.16 Permission Model — ADD (M2)
> Role/permission claims are **embedded in the short-lived session JWT** (≤ 15 min) to avoid
> per-request permission lookups. Sensitive operations re-verify against the Identity module.
> Claim changes take effect on token refresh or via explicit revocation.

### 7.25 Region-Aware Identity — CLARIFY (ADR-001)
> Identity is global; business data is regional. Auth records are not residency-scoped; business PII
> is. See ADR-001 for the residency classification table.

---

## Chapter 8 — AI Platform

### 8.5 AI Gateway — ADD (ADR-004)
> The AI Gateway is the **sole enforcement point** for residency-constrained provider routing. It
> filters the eligible provider pool by the workspace `regionId`/compliance policy **before** any
> cost/latency/quality optimization.

### 8.7 Model Selection Policy — REPLACE (ADR-004, C4)
> Routing precedence is: **(1) residency/compliance filter (HARD) → (2) enterprise policy /
> approved models (HARD) → (3) task-type capability → (4) cost → (5) latency → (6) availability/
> failover within the permitted pool.** Region is a hard constraint, not an optimization input.
> Fallback never routes content across a residency boundary.

### 8.24 AI Cost Management — REPLACE (ADR-005, C5)
> Budgets are **enforced** by the AI Gateway (token/cost budgets, cost circuit breaker) and the
> Conversation Gateway (session/profile message limits). On breach, behavior degrades along the
> ladder: cheaper permitted model → cached/scripted response → human-handoff/capture-contact →
> soft block. Every breach emits metrics and events for FinOps and alerting.

---

## Chapter 9 — Work Item Engine

### 9.18 Automation Engine — ADD (H5)
> Automation chains are protected against runaway execution: a **maximum chain depth**, a
> **per-Work-Item automation-execution counter within a window**, and **cycle detection**. On breach,
> the automation is parked in a dead-letter state and an alert + escalation is raised (Ch. 9.22).

### 9.24 Work Item States — ADD (M4)
> The Operational States (Open/Waiting/Blocked/Resolved/Closed) and Lifecycle States
> (Created/Qualified/Assigned/Working/Waiting/Completed/Archived) are related by an explicit
> **state-mapping table** (see Diagrams §Domain). Implementations must use this mapping; the two
> dimensions are tracked independently but only valid combinations are permitted.

### 9.27 Search — CLARIFY (ADR-002)
> Work Item search and multi-field filtering are served by the operational read model (ADR-002), not
> Firestore composite indexes.

---

## Chapter 10 — Conversation Engine

### 10.10 Conversation Gateway — REPLACE (ADR-005, C5)
> The Conversation Gateway enforces concrete anonymous-surface controls: **per-session and per-profile
> message/token budgets**, **sliding-window rate limits** keyed on IP + device fingerprint + session,
> a **per-profile cost circuit breaker**, **prompt-injection/content sanitization**, and
> **anomaly-triggered bot challenges** (never blanket). Legitimate first-time visitors are not
> challenged. See ADR-005 for the degradation ladder.

### 10.11 Visitor Session — CLARIFY (ADR-005)
> Visitors remain accountless. Sessions are metered and rate-limited; on budget exhaustion the Front
> Desk switches to capture-contact mode (collect name+email, create a Work Item) rather than blocking
> outright, preserving lead capture under load.

---

## Chapter 11 — Data Architecture

### 11.24 Transactions — REPLACE (ADR-007, H4)
> State changes and their domain events are committed atomically using the **transactional outbox
> pattern**: the business write and outbox event documents are written in one Firestore transaction;
> a Firestore-triggered Cloud Function relays outbox events to Pub/Sub. Pub/Sub publication is
> **never** performed inside application code as a dual-write. Consumers are **idempotent** (keyed on
> `eventId`); ordering uses `aggregateId` as the ordering key where required.

### 11.25 Firestore Indexing — ADD (ADR-002, H6)
> Composite indexes are limited to the small fixed set required for native MVP queries. Multi-field,
> full-text, date-range, and per-tenant custom-field queries are served by the operational read model
> (ADR-002), avoiding unbounded composite-index growth.

### 11.30 Backup Strategy — CLARIFY (L4)
> Firestore Point-in-Time Recovery (7-day window) is enabled for production. Restores are tested
> quarterly (Ch. 3.24, Appendix J).

---

## Chapter 12 — Backend & Services

### 12.3–12.5 Service Catalog — REPLACE (ADR-003, C3)
> Dotstrap runs as a **modular monolith** (`dotstrap-core`) containing the 15 domains as **enforced
> internal modules**, plus **two day-one extracted services**: `ai-gateway` and `conversation-engine`.
> The 15 "services" are **bounded modules** with in-process interfaces, not 15 deployables. Modules
> never access each other's persistence; they communicate through published interfaces and events.

### 12.6 API Gateway — CLARIFY (M3, ADR-003)
> External traffic enters through **Google Cloud API Gateway** (Apigee reserved for Enterprise Stage),
> which performs authN/authZ offload, rate limiting, and region resolution from the JWT `regionId`.
> Internal module calls are in-process; inter-service calls use service identities + mTLS.

### 12.11–12.15 Event Architecture / Idempotency — ADD (ADR-007)
> Events flow through the transactional outbox (ADR-007) with a **versioned event envelope** and a
> **schema registry** validated in CI. Idempotency applies to **both** write endpoints (via
> `Idempotency-Key`) **and** event consumers (via `eventId`). Each subscription has a DLQ with
> exponential backoff.

### 12.31 Service Deployment — REPLACE (ADR-003)
> "Independent repository/pipeline/version/rollback/scaling per service" applies to **extracted
> deployables** (`dotstrap-core`, `ai-gateway`, `conversation-engine` today). A module graduates to
> its own deployable only when it meets **≥ 2 extraction criteria** (independent scaling, conflicting
> deploy cadence, distinct security boundary, dedicated owning team), documented in a new ADR.

---

## Chapter 13 — Frontend

### 13.2 Platform Strategy — ADD (ADR-006)
> The public Profile page is a **Next.js-rendered surface** (marketing-web context); the authenticated
> application is Flutter. Both consume the same backend APIs and design tokens.

### 13.4 Technology Stack — CLARIFY (H2)
> The shared `design_system` provides **tokens**, not components. Components are implemented per
> platform.

### 13.25 Accessibility — ADD (H1, ADR-006)
> Flutter Web uses the **HTML renderer by default**. WCAG AA compliance is a **tested acceptance
> gate**; semantic annotations are required in the Definition of Done and validated with screen-reader
> automation.

---

## Chapter 14 — Security

### 14.6 Authorization — CLARIFY (M2, ADR-001)
> Authorization uses RBAC with permission claims embedded in short-lived JWTs; sensitive operations
> re-verify server-side.

### 14.11 Secret Management — ADD (M5)
> Secrets rotate on a **90-day automated cadence** via Secret Manager. Signing keys (JWT) and provider
> credentials are versioned; rotation is non-disruptive (overlapping validity).

### 14.12 / 14.17 Tenant Isolation — ADD (H3)
> Cross-tenant isolation is enforced by the repository layer and validated by automated CI tests;
> Firestore Security Rules are defense-in-depth.

### 14.20–14.21 Abuse Detection — ADD (ADR-005)
> The anonymous Conversation surface is protected by session/profile budgets, rate limiting, cost
> circuit breakers, and anomaly-triggered bot challenges (ADR-005).

### 14.22–14.23 Compliance / Privacy — ADD (ADR-004, M6)
> AI inference honors data residency (ADR-004): prompt content never leaves the workspace's region.
> Visitor consent follows a full lifecycle (capture/withdraw/expiry/re-consent) and right-to-erasure
> propagates across Firestore, search read model, BigQuery, and backups (Appendix D).

---

## Chapter 15 — DevOps & Operations

### 15.9 Cloud Run Deployment — REPLACE (ADR-003)
> Cloud Run hosts `dotstrap-core` (modular monolith), `ai-gateway`, and `conversation-engine`, each
> deployed per region; the global identity anchor runs in the global project. `ai-gateway` and
> `conversation-engine` run with `min-instances ≥ 1` to mitigate cold starts (G8).

### 15.25 Disaster Recovery — REPLACE (H9)
> DR targets are quantified per tier (Ch. 3.24). Restore tests are performed quarterly and after any
> change to the backup pipeline.

### 15.29 Cost Optimization — ADD (M7)
> Billing alerts and **per-workspace cost tagging/allocation** are enabled from launch. Full FinOps
> dashboards (per-conversation, per-Work-Item, per-provider AI cost) land at Growth Stage
> (Appendix J).

### 15.32 SLOs — ADD (G3)
> An **error-budget policy** governs releases: when a Tier-1 service's error budget is exhausted,
> non-critical releases to that service are frozen until the budget recovers (Appendix J).

---

## Chapter 17 — Analytics

### 17.27 Data Warehouse — REPLACE (ADR-002, H7)
> The analytical warehouse is **BigQuery**, fed from the event stream (ADR-007) via region-scoped
> Pub/Sub → BigQuery subscriptions. It is separate from the operational search read model and is
> never queried on the request path. EU events land in EU datasets (residency).

### 17.4–17.5 Event Model — ADD (ADR-007, G5)
> Events conform to the versioned envelope and schema registry defined in ADR-007 and the Event
> Catalog (Appendix E).

---

## Chapter 18 — Enterprise & Extensibility

### 18.11 Enterprise AI Policies — CLARIFY (ADR-004)
> Enterprise AI policies operate **within** the residency-constrained provider pool; they may further
> restrict, but never expand beyond, the region's allowlist.

### 18.21 Plugin Architecture — CLARIFY (H8, deferred)
> Plugins are **API/webhook-driven only** in all near-term stages; they cannot execute arbitrary code
> inside Dotstrap's runtime and cannot access internal datastores. Any future sandboxed-runtime
> capability requires a dedicated ADR (Platform Stage).

### 18.26 Custom Fields — CLARIFY (ADR-002, H6)
> Custom-field filtering is served exclusively by the operational read model (ADR-002), never by
> Firestore composite indexes. Implemented at Enterprise Stage.

---

## Chapter 20 — Governance

### 20.5 ADR Process — ADD
> The following ADRs are ratified and form the initial Decision Log (Appendix A):
> ADR-001 Identity & Region Model, ADR-002 Data Platform & Read Model, ADR-003 Service Topology,
> ADR-004 AI Residency & Provider Routing, ADR-005 Anonymous AI Abuse Protection,
> ADR-006 Public Profile Rendering, ADR-007 Transactional Outbox & Event Delivery.

### 20.13 Dependency Management — ADD (M1, G10)
> Dependency updates are automated (Renovate/Dependabot) with pinned versions; SBOM generation and
> vulnerability gating are enabled from Growth Stage.
