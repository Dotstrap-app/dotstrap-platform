# Dotstrap Engineering Execution Plan — Deliverables 1–20

Version: 1.0
Status: Execution-Ready
Scope: Cross-cutting execution artifacts. Implements the frozen Architecture Package; changes nothing
in it. Phase-by-phase detail is in [phases.md](phases.md).

Team codes used throughout: **PLT** Platform/Infra, **IDN** Identity, **CORE** Core-Domain,
**AIE** AI/Conversation, **WEB** Marketing-Web (Next.js), **APP** Flutter-App, **DATA** Data/Analytics,
**SEC** Security, **QA** Quality, **SRE** Reliability.

---

## 1. Repository Implementation Roadmap

Repositories are fixed by ADR-003 (three deployables) + ADR-006 (Next.js public surface) + shared
contracts. No repository implies a new technology or a new module boundary.

| # | Repository | Deployable? | Owner | Created In | Purpose |
|---|---|---|---|---|---|
| R1 | `dotstrap-infra` | IaC | PLT | Phase 0 | GCP projects (global + regional), Cloud Run, Pub/Sub, Secret Manager, networking |
| R2 | `dotstrap-contracts` | Library | CORE+AIE | Phase 1 | API contracts (OpenAPI), event schemas/registry (ADR-007), error catalog |
| R3 | `dotstrap-design-tokens` | Library | WEB+APP | Phase 2 | Tokens Studio + Style Dictionary outputs (tokens only, H2) |
| R4 | `dotstrap-core` | Cloud Run | CORE | Phase 1 | Modular monolith — 15 bounded modules |
| R5 | `ai-gateway` | Cloud Run | AIE | Phase 9 | Residency-first provider routing (ADR-004) |
| R6 | `conversation-engine` | Cloud Run | AIE | Phase 8 | Public anonymous surface + abuse controls (ADR-005) |
| R7 | `dotstrap-web` | Next.js | WEB | Phase 2 | Marketing + public Profile SSR (ADR-006) |
| R8 | `dotstrap-app` | Flutter | APP | Phase 2 | Authenticated app (HTML renderer default, ADR-006) |

Roadmap order: R1 → R2/R3 → R4 → R7/R8 → R6 → R5, with feature modules layered into R4 per §3.

---

## 2. Project Folder Creation Order

Folders are created just-in-time as their module/phase begins (Principle 1: architecture before
implementation; Principle 2: correct shape from day one). This order names **where** code lands; it is
not scaffolding.

```
1.  dotstrap-infra/            (Phase 0)  envs/{global,in,eu,us}, modules/{run,pubsub,firestore,secrets}
2.  dotstrap-contracts/        (Phase 1)  apis/, events/{schemas,registry}/, errors/
3.  dotstrap-core/             (Phase 1)  platform/{repository,eventbus,outbox,auth,tenancy,observability}
4.  dotstrap-design-tokens/    (Phase 2)  tokens/, build/{css,ts,dart}
5.  dotstrap-web/              (Phase 2)  app/(marketing), app/[username] (Profile SSR)
6.  dotstrap-app/              (Phase 2)  lib/{core,features,routing,theme}
7.  dotstrap-core/modules/identity        (Phase 4)
8.  dotstrap-core/modules/organization    (Phase 5)
9.  dotstrap-core/modules/workspace       (Phase 6)
10. dotstrap-core/modules/profile         (Phase 7)
11. conversation-engine/                  (Phase 8)
12. ai-gateway/                           (Phase 9)
13. dotstrap-core/modules/skill           (Phase 10)
14. dotstrap-core/modules/workitem        (Phase 11)  ⭐ system of record
15. dotstrap-core/modules/task            (Phase 11)
16. dotstrap-app/features/inbox           (Phase 12)
17. dotstrap-core/modules/notification    (Phase 13)
18. dotstrap-core/modules/analytics       (Phase 14)
19. dotstrap-core/modules/search-indexer  (Phase 14, Growth read model)
20. dotstrap-core/modules/billing         (Phase 15)
21. dotstrap-core/modules/integration     (Phase 16)
22. dotstrap-core/modules/audit           (Phase 3, cross-cutting; hardened Phase 17)
```

The 15 bounded modules are exactly those in Appendix B/C. Import-boundary lint (ADR-003) is enabled
the moment `dotstrap-core/platform` exists.

---

## 3. Module Implementation Order

Ordered by dependency (see §6). Each module ships with its repository, published interface, events,
tests, and docs (Principle 19).

1. **Platform substrate** (repository layer, outbox, event bus, tenancy guard, observability) — enables
   Principles 5, 6, 7, 15.
2. **Audit** (append-only) — must exist before security-sensitive actions occur.
3. **Identity** (global anchor + membership index, ADR-001).
4. **Organization** → 5. **Workspace** → 6. **Profile** (tenancy chain).
7. **Conversation** (via `conversation-engine`, ADR-005).
8. **AI Gateway** consumption (ADR-004) — enables real inference for Conversation/Skill.
9. **Skill** (qualification rules feeding Work Items).
10. **Work Item** ⭐ + **Task** (system of record, ADR-002/007).
11. **Notification** → 12. **Analytics** + **Search-Indexer** → 13. **Billing** → 14. **Integration**.

Order is fixed by architecture dependencies; modules are never merged or re-split.

---

## 4. Sprint Plan

Two-week sprints. Sprint scope maps to phases (§ phases.md). Sprints are capacity guidance, not
architecture; teams may parallelize independent tracks (§7 critical path).

| Sprint | Phase(s) | Primary Outcome |
|---|---|---|
| S1 | Phase 0 | Dev environment + infra skeleton (global + one region) reproducible |
| S2 | Phase 1 | `dotstrap-core` platform substrate: repository, outbox, event bus, tenancy, observability, contracts + schema registry |
| S3 | Phase 2 | Design tokens pipeline; `dotstrap-web` + `dotstrap-app` shells; a11y gate wired |
| S4 | Phase 3 | Firebase Auth (global anchor), JWT minting, Audit module |
| S5 | Phase 4 | Identity module + membership index + region routing at API Gateway |
| S6 | Phase 5–6 | Organization + Workspace + tenant isolation CI gate green |
| S7 | Phase 7 | Profile module + public Profile SSR (Next.js) |
| S8 | Phase 8 | `conversation-engine` + abuse controls (ADR-005) — anonymous chat (mocked model) |
| S9 | Phase 9 | `ai-gateway` + per-region allowlist + provenance logging (ADR-004) |
| S10 | Phase 10 | Skill engine + qualification → structured output |
| S11–S12 | Phase 11 | Work Item + Task engine (system of record) + outbox events |
| S13 | Phase 12 | Inbox (Flutter) on native Firestore queries |
| S14 | Phase 13 | Notification module (event consumer) |
| S15 | Phase 14 | Analytics + BigQuery sink + Search read model (Growth) |
| S16 | Phase 15 | Billing + plan quotas |
| S17 | Phase 16 | Integrations (webhooks, signed) |
| S18 | Phase 17 | Production hardening (security, reliability, DR test) |
| S19 | Phase 18 | Public launch (staged rollout) |

---

## 5. Milestone Plan

| Milestone | Definition of Done | Gates On |
|---|---|---|
| **M0 — Foundation Ready** | Reproducible infra (global + one region); CI green; platform substrate + outbox operational | Phases 0–2 exit |
| **M1 — Identity & Tenancy** | Global auth anchor; region routing; tenant-isolation CI gate green (H3) | Phases 3–6 exit |
| **M2 — Public Front Desk (metered)** | Anonymous Profile chat via `conversation-engine` with abuse controls live (ADR-005) | Phases 7–8 exit |
| **M3 — AI Live** | `ai-gateway` residency routing enforced; provenance logged (ADR-004) | Phase 9 exit |
| **M4 — Work Item Loop** | Conversation → Skill → Work Item → Inbox end-to-end (the MVP golden flow) | Phases 10–12 exit |
| **M5 — Operable** | Notifications, analytics/warehouse, search read model, billing, integrations | Phases 13–16 exit |
| **M6 — Production Ready** | Prod-readiness checklist (§20) fully green; DR tested; GO reaffirmed | Phase 17 exit |
| **M7 — Launched** | Staged public rollout complete; SLOs steady | Phase 18 exit |

---

## 6. Dependency Graph

```mermaid
graph TB
    P0[Phase 0 Dev Env] --> P1[Phase 1 Repo Bootstrap + Platform Substrate]
    P1 --> P2[Phase 2 Design System]
    P1 --> P3[Phase 3 Authentication]
    P3 --> P4[Phase 4 Identity]
    P4 --> P5[Phase 5 Organization]
    P5 --> P6[Phase 6 Workspace]
    P6 --> P7[Phase 7 Profile]
    P2 --> P7
    P7 --> P8[Phase 8 Conversation Engine]
    P8 --> P9[Phase 9 AI Gateway]
    P9 --> P10[Phase 10 Skill Engine]
    P10 --> P11[Phase 11 Work Item Engine]
    P8 --> P11
    P11 --> P12[Phase 12 Inbox]
    P11 --> P13[Phase 13 Notifications]
    P11 --> P14[Phase 14 Analytics + Search Read Model]
    P6 --> P15[Phase 15 Billing]
    P11 --> P16[Phase 16 Integrations]
    P12 --> P17[Phase 17 Production Hardening]
    P13 --> P17
    P14 --> P17
    P15 --> P17
    P16 --> P17
    P17 --> P18[Phase 18 Public Launch]
    subgraph Cross[Cross-cutting from Phase 1]
      OUT[Outbox + Event Bus ADR-007]
      TEN[Tenancy Guard H3]
      OBS[Observability P15]
      AUD[Audit]
    end
    P1 --> OUT
    P1 --> TEN
    P1 --> OBS
    P3 --> AUD
```

Hard prerequisites (architecture-mandated): outbox before any event consumer (ADR-007); tenancy guard
before any business write (H3); `ai-gateway` before real inference (ADR-004); abuse controls before any
public inference (ADR-005, launch-blocking).

---

## 7. Critical Path Analysis

**Critical path (longest dependent chain):**

```
Phase 0 → Phase 1 (platform substrate + outbox) → Phase 3 (auth) → Phase 4 (identity) →
Phase 6 (workspace + tenancy gate) → Phase 8 (conversation-engine + abuse) → Phase 9 (ai-gateway) →
Phase 10 (skill) → Phase 11 (work item) → Phase 12 (inbox) → Phase 17 (hardening) → Phase 18 (launch)
```

- **Longest pole:** Phase 11 (Work Item engine) — the system of record, most consumers depend on it.
- **Launch-blocking gate on the path:** Phase 8 abuse controls (ADR-005) must be complete before any
  public inference is enabled; it cannot be deferred.
- **Parallelizable off the path:**
  - Phase 2 (Design System) runs parallel to Phases 3–6.
  - `dotstrap-web` public Profile (Phase 7 WEB) parallel to `conversation-engine` backend (Phase 8 AIE).
  - Phases 13–16 (Notifications, Analytics, Billing, Integrations) parallelize once Work Item events
    exist (after Phase 11), subject to team capacity.
- **Float:** Billing (Phase 15) depends only on Workspace (Phase 6), so it has the most schedule float
  and can be pulled earlier if capacity allows.

---

## 8. Team Responsibilities

| Team | Owns (repos/modules) | Primary ADRs |
|---|---|---|
| **PLT** Platform/Infra | `dotstrap-infra`, `dotstrap-core/platform`, outbox relay, Pub/Sub | ADR-003, ADR-007 |
| **IDN** Identity | Identity module, global anchor, membership index | ADR-001 |
| **CORE** Core-Domain | Organization, Workspace, Profile, Skill, Work Item, Task | ADR-002 |
| **AIE** AI/Conversation | `conversation-engine`, `ai-gateway`, Conversation module | ADR-004, ADR-005 |
| **WEB** Marketing-Web | `dotstrap-web` (marketing + Profile SSR) | ADR-006 |
| **APP** Flutter-App | `dotstrap-app` (Dashboard, Inbox, Settings) | ADR-006 |
| **DATA** Data/Analytics | Analytics, Search-Indexer, BigQuery sink | ADR-002 |
| **SEC** Security | Tenancy gate, secrets rotation, threat model, abuse review | Principle 7/8, ADR-005 |
| **QA** Quality | Test strategy, isolation tests, eval harness | §10 |
| **SRE** Reliability | SLOs, error budgets, DR, runbooks, observability | H9, G3 |

Ownership rule (Appendix C): exactly one team writes each domain; all other access is via published
interfaces.

---

## 9. Development Phases

Nineteen phases (0–18) are detailed in [phases.md](phases.md). Summary:

| Phase | Name | Stage |
|---|---|---|
| 0 | Development Environment | Foundation |
| 1 | Repository Bootstrap + Platform Substrate | Foundation |
| 2 | Design System | Foundation |
| 3 | Authentication | MVP |
| 4 | Identity | MVP |
| 5 | Organization | MVP |
| 6 | Workspace | MVP |
| 7 | Profile | MVP |
| 8 | Conversation Engine | MVP |
| 9 | AI Gateway | MVP |
| 10 | Skill Engine | MVP |
| 11 | Work Item Engine | MVP |
| 12 | Inbox | MVP |
| 13 | Notifications | Growth |
| 14 | Analytics + Search Read Model | Growth |
| 15 | Billing | MVP/Growth |
| 16 | Integrations | Growth |
| 17 | Production Hardening | MVP |
| 18 | Public Launch | MVP |

---

## 10. Testing Strategy Per Phase

Testing is layered and gated. No phase exits with a failing gate (Readiness Report Go/No-Go discipline).

| Layer | Applies | Gate |
|---|---|---|
| Unit | every module | ≥ 80% on domain logic; required in CI |
| Contract | `dotstrap-contracts` consumers/producers | API + event-schema compatibility check in CI (ADR-007 G7) |
| **Tenant isolation** | every business write path | **Required security gate** — cross-tenant leak tests (H3); build fails on any leak |
| Integration | module ↔ Firestore/Pub/Sub | outbox atomicity + idempotent-consumer replay tests (ADR-007) |
| Abuse/load | `conversation-engine` | budget, rate-limit, circuit-breaker tests (ADR-005) — launch-blocking |
| Residency | `ai-gateway` | no cross-region content routing; allowlist filter tests (ADR-004) |
| **AI evaluation** | Skill/prompts | golden-dataset eval must meet/beat baseline before promotion (G4) |
| a11y | `dotstrap-web`, Flutter Web | WCAG 2.1 AA gate; Lighthouse ≥ 95 on Profile (ADR-006, Appendix I) |
| E2E | golden flow | Profile → Conversation → Skill → Work Item → Inbox green before M4 |
| Performance | APIs, Profile | P95 budgets (Appendix I) enforced in CI perf checks |
| DR restore | data stores | quarterly restore test meets RTO/RPO tiers (H9) |

Per-phase focus is listed in each phase's **Testing** section in [phases.md](phases.md).

---

## 11. CI/CD Rollout Plan

No new technology; standard GCP-native pipeline.

| Stage | Introduced | Controls |
|---|---|---|
| CI baseline | Phase 0 | lint, unit, build; import-boundary lint enabled with platform substrate (ADR-003) |
| Contract checks | Phase 1 | OpenAPI + event-schema registry validation (ADR-007) |
| Security gates | Phase 3 | tenant-isolation tests, secret-scanning, dependency scanning (SBOM deferred to Growth, M1) |
| Deploy pipeline | Phase 1 | per-deployable pipelines for `dotstrap-core`, `ai-gateway`, `conversation-engine`; per-region deploy |
| Progressive delivery | Phase 8 | feature flags (Principle 14) for staged rollout + kill-switch |
| Canary/rollback | Phase 17 | canary per region; automated rollback on SLO breach; error-budget freeze policy (G3) |
| Release orchestration | Phase 18 | staged regional rollout (§19) |

Every deployable has independent pipeline, version, and rollback (ADR-003 §12.31 applies to
deployables). `min-instances ≥ 1` for `ai-gateway` and `conversation-engine` (ADR-003, G8).

---

## 12. Infrastructure Rollout Plan

Provisioned via `dotstrap-infra`. Region-by-region; residency preserved.

| Step | Phase | Resources |
|---|---|---|
| Global project | 0 | `dotstrap-{env}-global`: Firebase Auth, identity Firestore, Secret Manager (signing keys) |
| First region | 0 | `dotstrap-{env}-eu`: Firestore, Cloud Storage, Cloud Run, Pub/Sub, Memorystore (counters), API Gateway, LB |
| Outbox transport | 1 | Pub/Sub topics (region-scoped) + DLQs; outbox relay Cloud Function |
| Observability | 1 | Cloud Logging/Monitoring/Trace; dashboards; alert policies |
| CDN/SSR | 2/7 | Next.js hosting + CDN for marketing/Profile (ISR) |
| AI egress | 9 | per-region provider allowlist config; provenance log sink |
| Warehouse | 14 | BigQuery region-scoped datasets; Pub/Sub → BigQuery subscriptions |
| Search store | 14 | Typesense/Algolia (Growth) per region |
| Additional regions | 17 | replicate `in`, `us` from the same modules; membership index remains global |

Backups: Firestore PITR (7-day) + daily export from Phase 1; quarterly restore tests from Phase 17
(H9). All backups region-resident.

---

## 13. Database Rollout Plan

Strictly follows ADR-002 phasing. **No SQL at MVP.**

| Stage | Read/Write | Introduced |
|---|---|---|
| System of record | Firestore (regional) — Work Items, Conversations, Messages, Tasks, Audit | Phase 1+ |
| MVP queries | Firestore native + small fixed composite-index set (Inbox status/priority/assignee) | Phase 12 |
| Growth read model | Managed search (Typesense/Algolia) via outbox → Pub/Sub → indexer; ≤5s lag; backfill by replay | Phase 14 |
| Analytics warehouse | BigQuery via region-scoped Pub/Sub subscription | Phase 14 |
| Scale read model | Cloud SQL/AlloyDB relational read model — **deferred to Scale**, not built now | Future |
| Custom-field query | served by search read model — **deferred to Enterprise** | Future |

Migrations: additive, reversible, flag-gated (Principle 13). Read routing is behind a repository
interface so introducing the search read model changes no feature code (ADR-002).

---

## 14. AI Rollout Plan

Follows ADR-004 (residency) + ADR-005 (abuse). Enforcement only through `ai-gateway`.

| Step | Phase | Detail |
|---|---|---|
| Gateway stub + provenance schema | 8 | `conversation-engine` calls a mocked gateway; provenance log shape fixed |
| Per-region allowlist + DPAs | 9 | `{regionId, provider, endpointRegion, capabilities, retentionMode, dpaRef, version}` |
| Residency-first routing | 9 | HARD residency/policy filter before cost/latency; no cross-region content fallback |
| Budgets + circuit breaker | 8–9 | session/profile token+message budgets; cost breaker (ADR-005) |
| Prompt/eval lifecycle | 10 | golden datasets; promote only on meeting baseline (G4) |
| Degradation ladder | 8 | cheaper→cached→human-handoff/capture-contact→soft block |
| Zero/limited retention | 9 | no-training/zero-retention provider modes recorded in allowlist |
| Regional cost dashboards | 9/14 | per-region AI spend + alerts (FinOps at MVP; full showback Growth, M7) |

Launch gate: no public inference is enabled until abuse controls (ADR-005) and residency routing
(ADR-004) are both verified.

---

## 15. Security Rollout Plan

Security is built-in, not bolted on (Principle 8). Sequence:

| Control | Phase | Reference |
|---|---|---|
| Import-boundary lint (no direct datastore access) | 1 | Principle 6, ADR-003 |
| Tenancy guard + cross-tenant isolation CI gate | 1→6 | H3 (required gate) |
| Global auth anchor + short-lived JWT (≤15m) | 3 | ADR-001 |
| Audit trail (append-only) | 3 | Principle 8 |
| RBAC + permission claims; sensitive-op re-verify | 4 | M2 |
| Secret Manager + 90-day rotation | 3 | M5 |
| Anonymous abuse controls (budgets, rate limit, breaker, bot challenge) | 8 | ADR-005 (launch-blocking) |
| AI residency enforcement + provenance | 9 | ADR-004 |
| PII classification + residency pinning | 7+ | Appendix D |
| Consent lifecycle + right-to-erasure cascade | 7/14 | M6, G6 |
| Signed webhooks + replay protection | 16 | Appendix H |
| Threat-model review + pen test | 17 | Diagrams §7 |
| Dependency scanning (SBOM deferred to Growth) | 3 / Growth | M1 |

Security checklist (Diagrams §7.3) is part of every feature's Definition of Done.

---

## 16. Feature Implementation Order

Ordered to reach the **MVP golden flow** (Profile → Conversation → Skill → Work Item → Inbox) as early
as safely possible, then broaden.

1. Auth + session (JWT) → 2. Membership/workspace switching → 3. Tenant-isolated CRUD baseline →
4. Public Profile page (SSR) → 5. Anonymous conversation (metered) → 6. AI inference (residency-routed) →
7. Skill qualification → 8. Work Item creation from conversation → 9. Inbox list/filter →
10. Work Item detail + tasks + timeline → 11. Notifications → 12. Analytics dashboards →
13. Search-powered Inbox (Growth) → 14. Billing/plans → 15. Integrations/webhooks.

Feature 5 cannot ship before abuse controls; feature 6 cannot ship before residency routing.

---

## 17. Risk Register

| ID | Risk | Likelihood | Impact | Owner | Mitigation | Trigger |
|---|---|---|---|---|---|---|
| RK-1 | Tenant isolation regression | Med | Critical | SEC | Mandatory CI isolation gate; repository-only access; review | Any leak test failure |
| RK-2 | Anonymous AI cost blowout at launch | Med | High | AIE | ADR-005 budgets + circuit breaker before public inference | Spend velocity alert |
| RK-3 | AI residency violation | Low | Critical | AIE | HARD residency filter; no cross-region fallback; provenance audit | Provenance flag anomaly |
| RK-4 | Outbox lost/duplicate events | Low | High | PLT | Atomic write + idempotent consumers + reconciler + DLQ | Unpublished-outbox age alert |
| RK-5 | Search read-model lag > 5s | Med | Med | DATA | Firestore native fallback; lag SLO | Sustained lag alert |
| RK-6 | Flutter Web a11y/SEO gaps | Med | Med | WEB/APP | Profile on Next.js SSR; HTML renderer; a11y gate | Lighthouse/a11y regression |
| RK-7 | Scope creep into deferred items (relational, plugins, custom IdP) | Med | Med | PM | Enforce Appendix K deferrals; require ADR to change | Backlog item outside scope |
| RK-8 | Module boundary erosion (monolith → mud) | Med | High | PLT | Import-boundary lint; interface-only cross-module calls | Lint violation |
| RK-9 | New-region provider allowlist gap | Low | High | AIE | Region cannot launch without ≥1 permitted provider | Region onboarding |
| RK-10 | Cold starts on public/AI surfaces | Low | Med | SRE | `min-instances ≥ 1` (G8) | Latency SLI breach |
| RK-11 | DR objectives unverified | Low | High | SRE | Quarterly restore tests; RTO/RPO tiers (H9) | Missed restore test |
| RK-12 | Secret exposure/rotation lapse | Low | High | SEC | Secret Manager, 90-day rotation, secret scanning | Scan finding |

---

## 18. Technical Debt Policy

- **Definition:** any deliberate deviation from the architecture's intended shape taken to meet a
  schedule. Debt is only permissible if it does **not** violate an ADR, Principle, or Amendment.
- **Never-debt list (hard rules, may not be shortcut):** tenant isolation (H3), outbox for events
  (ADR-007), residency routing (ADR-004), anonymous abuse controls (ADR-005), repository-only
  persistence (Principle 6), secrets in Secret Manager (M5).
- **Recording:** every accepted debt item gets a ticket tagged `tech-debt` with: reason, the correct
  target state, risk, and a remediation milestone. Debt that touches architecture requires a
  superseding ADR (Principle 12) — i.e., it is not debt, it is an architecture change and is out of
  scope for this plan.
- **Budget:** each team caps active debt; exceeding the cap freezes new feature work until reduced.
- **Review:** debt register reviewed at each milestone (M0–M7); debt tied to a phase must be cleared
  before that phase's Exit Criteria unless explicitly carried with SRE+SEC sign-off.
- **Interaction with error budget (G3):** a service over its error budget may not take on new debt.

---

## 19. Release Plan

Progressive, region-by-region, flag-gated (Principle 14).

| Step | Description | Gate |
|---|---|---|
| Internal alpha | Single region (`eu`), team-only, feature flags off for public | M4 golden flow green |
| Private beta | Invited profiles; abuse controls + residency live | M5 + abuse/residency verified |
| Production hardening | Canary in `eu`; SLO + error-budget wiring; DR test | M6 prod-readiness green (§20) |
| Staged GA | Enable region-by-region (`eu` → `us` → `in`); each region requires ≥1 permitted AI provider | Per-region readiness |
| Full GA | All target regions live; marketing launch | SLOs steady over soak window |

Rollback: every release is flag-disablable and version-rollbackable per deployable; error-budget
exhaustion triggers a release freeze on the affected service (G3).

---

## 20. Production Readiness Checklist

Gate for **M6 → M7 (public launch)**. Launch only if **all** are ✅. Mirrors the Architecture
Readiness Report Go criteria.

**Architecture & scope**
- [ ] Only approved architecture implemented; no new technologies, no module merges/splits.
- [ ] All deferred items (relational read model, plugins, custom IdP, custom-field query) remain out of scope.

**Security**
- [ ] Tenant-isolation CI gate green; no cross-tenant leak (H3).
- [ ] Short-lived JWT (≤15m) + RBAC; sensitive-op re-verification (ADR-001, M2).
- [ ] Secrets in Secret Manager; 90-day rotation active (M5).
- [ ] Anonymous abuse controls verified under load (ADR-005) — launch-blocking.
- [ ] AI residency routing verified; no cross-region content; provenance logged (ADR-004).
- [ ] Consent lifecycle + right-to-erasure cascade verified (M6, G6).
- [ ] Threat-model review + pen test complete; signed webhooks (Appendix H).

**Reliability**
- [ ] SLOs + SLIs defined and dashboarded; error-budget policy wired (G3, H9).
- [ ] RTO/RPO tiers met in a real restore test (H9).
- [ ] Outbox reconciler + DLQs monitored; idempotent consumers verified (ADR-007).
- [ ] `min-instances ≥ 1` on `ai-gateway` + `conversation-engine` (G8).

**Data**
- [ ] Firestore system-of-record + PITR enabled; backups region-resident.
- [ ] Search read model lag ≤ 5s with Firestore fallback (ADR-002).
- [ ] BigQuery datasets region-scoped (residency).

**Quality & Ops**
- [ ] E2E golden flow green; performance budgets met (Appendix I).
- [ ] a11y (WCAG 2.1 AA) + Lighthouse ≥ 95 on Profile (ADR-006).
- [ ] AI evaluation baseline met for shipped prompts/skills (G4).
- [ ] Runbooks exist for Tier-1/Tier-2 services; on-call established.
- [ ] Per-region AI cost dashboards + alerts live (M7).
- [ ] Feature flags + rollback verified per deployable.

**Sign-off**
- [ ] SEC, SRE, QA, and Chief Architect sign-off recorded.
- [ ] Go/No-Go reaffirmed against the Architecture Readiness Report → **GO**.
