# Dotstrap Architecture Package — Manifest

Version: 1.0 (Implementation-Ready)
Status: FINAL — Engineering Kickoff Authorized (see Readiness Report)
Authority: Final Architecture Review Authority, ratifying the ARB Reconciliation Verdict (2026-07-24)

---

## Purpose

This package is the **implementation-ready** companion to the Dotstrap Engineering Constitution
(`Dotstrap.md`). It does **not** replace the Constitution. It:

1. Applies every ARB decision classified **ACCEPT** or **ACCEPT WITH MODIFICATION**.
2. Resolves the five Critical findings (C1–C5) and the High findings (H1–H9).
3. Adds the formal engineering artifacts the narrative Constitution lacked
   (ADRs, ERD, C4 diagrams, threat model, failure matrix, event catalog, etc.).

The Constitution remains the **primary architecture document**. Where a statement in the
Constitution conflicts with an ADR in this package, **the ADR overrides** (per the ARB verdict),
and the corresponding Constitution amendment is recorded in
[`constitution-amendments.md`](./constitution-amendments.md).

---

## Document Precedence

```
ARB Reconciliation Verdict  (final, overrides all)
        │
        ▼
Architecture Decision Records (ADR-001 … ADR-007)
        │
        ▼
Constitution Amendments  (applied edits to Chapters 3,4,7,8,9,10,11,12,13,14,15,17,18)
        │
        ▼
Dotstrap Engineering Constitution (Chapters 1–20, primary narrative)
        │
        ▼
Architecture Review Report  (historical context only)
```

---

## Package Contents

| File | Purpose |
|---|---|
| [`README.md`](./README.md) | This manifest + document precedence + traceability |
| [`engineering-principles.md`](./engineering-principles.md) | Permanent engineering principles (Appendix G source) |
| [`constitution-amendments.md`](./constitution-amendments.md) | Exact chapter edits applying ARB decisions |
| [`diagrams.md`](./diagrams.md) | All C4/domain/identity/AI/event/data/security/reliability diagrams |
| [`appendices.md`](./appendices.md) | Appendices A–L |
| [`readiness-report.md`](./readiness-report.md) | Architecture Readiness Report + Go/No-Go |
| [`adr/ADR-001-identity-and-region-model.md`](./adr/ADR-001-identity-and-region-model.md) | Identity & Region Model |
| [`adr/ADR-002-data-platform-and-read-model.md`](./adr/ADR-002-data-platform-and-read-model.md) | Data Platform & Read Model |
| [`adr/ADR-003-service-topology.md`](./adr/ADR-003-service-topology.md) | Service Topology & Extraction Strategy |
| [`adr/ADR-004-ai-residency-and-provider-routing.md`](./adr/ADR-004-ai-residency-and-provider-routing.md) | AI Residency & Provider Routing |
| [`adr/ADR-005-anonymous-ai-abuse-protection.md`](./adr/ADR-005-anonymous-ai-abuse-protection.md) | Anonymous AI Abuse & Cost Protection |
| [`adr/ADR-006-public-profile-rendering.md`](./adr/ADR-006-public-profile-rendering.md) | Public Profile Rendering Strategy |
| [`adr/ADR-007-transactional-outbox-and-event-delivery.md`](./adr/ADR-007-transactional-outbox-and-event-delivery.md) | Transactional Outbox & Event Delivery |

---

## Traceability Matrix — ARB Decision → Artifact

| ARB Finding | Decision | Primary Artifact | Constitution Chapters Amended |
|---|---|---|---|
| C1 Identity/Region | Accept w/ Mod | ADR-001 | 3.16–3.17, 4.27, 7.9, 7.25 |
| C2 Datastore/Read Model | Accept w/ Mod | ADR-002 | 4.12, 3.19, 11.25, 17.27 |
| C3 Service Topology | Accept | ADR-003 | 12.3–12.5, 12.31, 15.9 |
| C4 AI Residency | Accept | ADR-004 | 8.5, 8.7, 8.13, 14.22 |
| C5 Anonymous Abuse | Accept | ADR-005 | 8.24, 10.10, 14.20–14.21 |
| H1 Flutter Web a11y / Profile | Accept w/ Mod | ADR-006 | 5.26, 13.2, 13.25 |
| H2 Design tokens vs components | Accept | Amendments | 4.14–4.15, 5.31, 13.4, 13.13 |
| H3 Tenant isolation enforcement | Accept | Diagrams §Identity, Appendix H | 7.9, 11.29, 14.12, 16.14 |
| H4 Transactional outbox | Accept | ADR-007 | 11.24, 12.11–12.15 |
| H5 Automation loop guard | Accept | Appendix F, Amendments | 9.18, 9.22 |
| H6 Custom-field indexing | Accept w/ Mod | ADR-002 | 18.26 |
| H7 Name warehouse/search | Accept | ADR-002 | 3.19, 17.27 |
| H8 Plugin execution model | Accept w/ Mod (record) | Amendments | 18.21, 18.34 |
| H9 RTO/RPO | Accept | Diagrams §Reliability, Appendix J | 3.24, 15.25, 15.32 |
| M2 Permission claims in JWT | Accept | Diagrams §Identity | 7.16, 14.6 |
| M4 State-machine mapping | Accept | Amendments | 9.24 |
| M5 Secret rotation cadence | Accept | Appendix H | 14.11 |
| M6 Consent lifecycle | Accept | Diagrams §Data | 6.8, 14.23 |
| M7 FinOps tagging/alerts | Accept w/ Mod | Appendix J | 15.29 |
| M3 API Gateway product | Accept w/ Mod | ADR-003 | 12.6 |
| M1 SBOM | Defer→Growth | Appendix H (noted) | 4.30, 20.13 |
| H8/plugins runtime | Defer→Platform | Amendments (noted) | 18.21 |
| G1–G10 (ARB-added) | Accept | Appendices B,C,D,E,F,G,I,J + Diagrams | multiple |

---

## Stage Definitions (referenced throughout)

| Stage | Trigger | Scope |
|---|---|---|
| **MVP** | Pre-PMF, first 100 users | Single end-to-end flow: Profile → Conversation → Skill → Work Item → Inbox |
| **Growth** | Sustained retention + revenue | Search read model, mobile apps, teams, integrations, FinOps dashboards, SBOM |
| **Scale** | Reliability at large scale | Relational read model (if needed), multi-region active operations |
| **Enterprise** | Regulated/large orgs | SAML/SCIM, custom IdP, custom fields query, white-label |
| **Platform** | Ecosystem | Marketplace, plugin runtime |

---

## How to consume this package

1. Read the [Engineering Principles](./engineering-principles.md) first — they govern all decisions.
2. Read the seven ADRs — they are the binding technical decisions.
3. Read [Constitution Amendments](./constitution-amendments.md) — the exact edits to apply to `Dotstrap.md`.
4. Use [Diagrams](./diagrams.md) and [Appendices](./appendices.md) as the implementation reference.
5. Confirm the [Readiness Report](./readiness-report.md) Go decision before scaffolding any repository.
