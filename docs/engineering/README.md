# Dotstrap Engineering Standards — The Technical Quality Bar

## Purpose
`docs/engineering/` defines **how software must be built** at Dotstrap:
concrete, checklist-grade standards for security, APIs, data, client behavior,
testing enforcement, observability, reliability, performance, AI safety, and
cost control. It is the technical companion to `docs/architecture/` (what we
build) and `docs/execution/` (how we sequence the build).

## Relationship to EKOS (docs/project/)
EKOS governs **process and knowledge flow** — how sessions hand off, how
decisions are recorded, how documentation stays honest. This package governs
**engineering quality** — the bar every implementation must clear. They are
deliberately separate (Law 1, Single Source of Truth, in
`docs/project/GOVERNANCE.md`): mixing "how we work" with "how we build" would
give one folder two unrelated responsibilities.

```
docs/architecture/   -> What are we building?          (frozen)
docs/execution/       -> How will we build it, in order? (frozen)
docs/engineering/      -> How must every implementation be built? (mutable, THIS)
docs/project/           -> Current project state + engineering workflow (EKOS)
docs/templates/          -> Reusable checklist/document templates
```

## Why 11 documents, not 20+
An initial review proposed one narrow document per topic (authn, authz,
encryption, secrets, secure-coding, threat-model, ... ~20+ files). That was
judged too heavy to maintain at startup scale. Related topics are
**consolidated** into one comprehensive document instead — same coverage,
far less maintenance overhead. See `docs/project/DECISIONS.md` D-006.

## Lifecycle
Every document here is **Mutable** — edited in place as standards evolve.
None are append-only; these are current rules, not a history log (the
*history* of why a standard changed belongs in `docs/project/DECISIONS.md` or
`LESSONS_LEARNED.md`, cross-referenced from here).

## Metadata Discipline (every standard follows this header)
So any AI or engineer knows when to read it, why it exists, and when to change
it — without guessing:

| Field | Meaning |
|---|---|
| Purpose | Why this standard exists |
| Owner | Who is accountable for keeping it current |
| Applies To | Which deployables/modules/surfaces it governs |
| When To Read | The trigger for consulting it before implementation |
| When To Update | The trigger for editing it |
| Related ADRs | Which frozen architecture decisions it operationalizes |
| Related Standards | Which other engineering docs it overlaps/depends on |
| Review Frequency | How often it must be revisited even with no trigger |

## Document Directory

| Document | Consolidates | Owner |
|---|---|---|
| CODING_STANDARDS.md | Coding standards, source control, developer experience | PLT |
| SECURITY.md | Security engineering, authn, authz, encryption, secrets, secure coding, threat modeling | SEC |
| PRIVACY_COMPLIANCE.md | Privacy engineering, regulatory compliance | SEC |
| API_DATA_STANDARDS.md | API engineering, data engineering | CORE |
| CLIENT_STANDARDS.md | Networking, offline-first, synchronization, caching, accessibility, i18n | WEB+APP |
| OBSERVABILITY_MONITORING.md | Observability, monitoring | PLT |
| RELIABILITY_SRE.md | Reliability engineering, SRE readiness, SLOs | PLT |
| TESTING_CI_CD.md | Testing strategy enforcement, CI/CD, DevOps | PLT |
| PERFORMANCE_SCALABILITY.md | Performance engineering, scalability | PLT |
| AI_ENGINEERING.md | AI-specific engineering standards | AIE |
| FINOPS_OPERATIONS.md | Cost engineering (FinOps), analytics conventions, operational readiness | PLT |

## Task -> Standard Lookup (read only what's relevant — see
DEVELOPMENT_PLAYBOOK "Relevant Engineering Standards")

| If you are implementing... | Read |
|---|---|
| Login, sessions, tokens | SECURITY.md |
| Role/permission checks, tenant access | SECURITY.md |
| Anything touching user data fields | PRIVACY_COMPLIANCE.md |
| A new/changed API endpoint or event | API_DATA_STANDARDS.md |
| A Firestore schema or migration | API_DATA_STANDARDS.md |
| Offline behavior in `apps/app` | CLIENT_STANDARDS.md |
| A cache layer (CDN, in-memory, client) | CLIENT_STANDARDS.md |
| UI components (web or app) | CLIENT_STANDARDS.md (accessibility + i18n) |
| Logging/tracing in any service | OBSERVABILITY_MONITORING.md |
| A new alert or dashboard | OBSERVABILITY_MONITORING.md |
| A new deployable or SLO | RELIABILITY_SRE.md |
| An incident runbook | RELIABILITY_SRE.md |
| Any new test | TESTING_CI_CD.md |
| A CI/CD pipeline change | TESTING_CI_CD.md |
| Anything performance-sensitive | PERFORMANCE_SCALABILITY.md |
| Anything in `ai-gateway` / `conversation-engine` | AI_ENGINEERING.md |
| Anything with a cost/budget implication | FINOPS_OPERATIONS.md |
| A go-live / launch checklist | FINOPS_OPERATIONS.md |

## Event -> Standard Matrix (impact analysis for this package)
Mirrors `docs/project/DOCUMENTATION_MATRIX.md`'s "ENG" column — this is the
detail behind it. Legend: x = update required, blank = not required.

| Event | COD | SEC | PRIV | API | CLI | OBS | REL | TEST | PERF | AI | FIN |
|---|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|
| New auth/session mechanism | | x | | | | | | | | | |
| New role/permission | | x | | | | | | | | | |
| New user-data field stored | | | x | x | | | | | | | |
| New/changed API or event schema | | | | x | | | | | | | |
| New client cache/offline behavior | | | | | x | | | | | | |
| New UI surface (web/app) | | | | | x | | | | | | |
| New log/metric/trace added | | | | | | x | | | | | |
| New alert/dashboard | | | | | | x | | | | | |
| New deployable or SLO target | | | | | | | x | | | | |
| New CI gate or test category | | | | | x* | | | x | | | |
| Performance budget changed | | | | | | | | | x | | |
| AI provider/prompt/eval change | | | | | | | | | | x | |
| Cost/budget guardrail changed | | | | | | | | | | | x |
| Public launch readiness review | x | x | x | x | x | x | x | x | x | x | x |

`x*` = client testing (e2e/a11y) crosses into CLIENT_STANDARDS.md.
Column key: COD=CODING_STANDARDS, SEC=SECURITY, PRIV=PRIVACY_COMPLIANCE,
API=API_DATA_STANDARDS, CLI=CLIENT_STANDARDS, OBS=OBSERVABILITY_MONITORING,
REL=RELIABILITY_SRE, TEST=TESTING_CI_CD, PERF=PERFORMANCE_SCALABILITY,
AI=AI_ENGINEERING, FIN=FINOPS_OPERATIONS.

## Review Cadence
| Cadence | Documents |
|---|---|
| Every milestone (M0, M1, ...) | SECURITY, RELIABILITY_SRE, TESTING_CI_CD |
| Every phase (docs/execution/phases.md) | API_DATA_STANDARDS, CLIENT_STANDARDS, AI_ENGINEERING |
| Quarterly or on trigger | CODING_STANDARDS, OBSERVABILITY_MONITORING, PERFORMANCE_SCALABILITY, FINOPS_OPERATIONS |
| Before each regional launch | PRIVACY_COMPLIANCE |

## Origin
Produced from a two-phase Engineering Readiness Review (see
`docs/project/HISTORY.md` Session 7, `docs/project/DECISIONS.md` D-006).
Phase A assessed engineering maturity across 36 categories; Phase B decided
placement without touching EKOS structurally.

## Last Updated
2026-07-26 — initial generation (v1.0.0), 11 standards + this index.
