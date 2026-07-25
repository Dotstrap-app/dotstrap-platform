# Dotstrap Implementation Artifacts — Diagrams

Version: 1.0
Status: Implementation-Ready. Every diagram matches the written architecture and the ratified ADRs.

Rendering: Mermaid fenced blocks. All diagrams are consistent with ADR-001…ADR-007 and the
Constitution amendments.

---

## 1. Architecture — C4 Model

### 1.1 C4 Level 1 — System Context

```mermaid
graph TB
    Visitor([Visitor<br/>unauthenticated])
    Owner([Profile Owner /<br/>Team Member])
    Admin([Org Administrator])
    Dev([Integration Developer])

    subgraph Dotstrap[Dotstrap Platform]
      P[AI Business Front Desk]
    end

    LLM[[AI Providers<br/>Claude / GPT / Gemini]]
    Ext[[External Systems<br/>Slack / Jira / HubSpot / Webhooks]]
    IdP[[Enterprise IdP<br/>SAML/SCIM - Enterprise Stage]]

    Visitor -->|converses via dotstrap.com/username| P
    Owner -->|manages Work Items| P
    Admin -->|governs org, policies| P
    Dev -->|Public API / Webhooks| P
    P -->|residency-constrained inference| LLM
    P -->|events / actions| Ext
    P -.->|future federated identity| IdP
```

### 1.2 C4 Level 2 — Container Diagram

```mermaid
graph TB
    subgraph Client[Client Surfaces]
      MW[Next.js Marketing +<br/>Public Profile SSR<br/>ADR-006]
      FA[Flutter App<br/>Web/Android/iOS<br/>authenticated]
    end

    APIGW[[Google Cloud API Gateway<br/>authN/authZ, rate limit,<br/>region resolution — ADR-003]]

    subgraph Global[Global Project]
      AUTH[(Firebase Auth<br/>identity anchor)]
      MIDX[(Membership Index<br/>Firestore)]
    end

    subgraph Region[Regional Project — per in/eu/us]
      CORE[dotstrap-core<br/>Modular Monolith<br/>15 bounded modules]
      CE[conversation-engine<br/>public surface — ADR-005]
      AG[ai-gateway<br/>residency routing — ADR-004]
      FS[(Firestore<br/>system of record)]
      ST[(Cloud Storage)]
      SR[(Search Read Model<br/>Typesense/Algolia — ADR-002)]
      PS{{Pub/Sub<br/>event bus}}
      RLX[Outbox Relay<br/>Cloud Function — ADR-007]
      RDS[(Redis/Memorystore<br/>rate/budget counters)]
    end

    BQ[(BigQuery<br/>analytics warehouse)]
    LLM[[AI Providers<br/>region-permitted]]
    EXT[[External Systems]]

    MW --> APIGW
    FA --> APIGW
    MW -->|anon conversation| CE
    APIGW --> CORE
    APIGW --> AUTH
    CORE --> AUTH
    CORE --> MIDX
    CE --> AG
    CORE --> AG
    AG -->|permitted pool| LLM
    CORE --> FS
    CORE --> ST
    CE --> RDS
    AG --> RDS
    FS --> RLX
    RLX --> PS
    PS --> SR
    PS --> BQ
    PS --> CORE
    CORE --> SR
    CORE --> EXT
```

### 1.3 C4 Level 3 — Component Diagram (dotstrap-core modules)

```mermaid
graph TB
    subgraph core[dotstrap-core]
      IDN[Identity Module]
      ORG[Organization Module]
      WSP[Workspace Module]
      PRF[Profile Module]
      SKL[Skill Module]
      WIN[Work Item Module ⭐ system of record]
      TSK[Task Module]
      NOT[Notification Module]
      ANA[Analytics Module]
      SRX[Search Indexer Module]
      INT[Integration Module]
      BIL[Billing Module]
      AUD[Audit Module]
      REPO[[Tenant-Scoped Repository Layer<br/>injects regionId+workspaceId — H3]]
    end
    WIN --> REPO
    TSK --> REPO
    PRF --> REPO
    SKL --> REPO
    NOT --> REPO
    ANA --> REPO
    INT --> REPO
    BIL --> REPO
    AUD --> REPO
    ORG --> REPO
    WSP --> REPO
    IDN --> REPO
    REPO --> FS[(Firestore)]
    SRX --> SRstore[(Search Read Model)]
    note[All cross-module calls use published interfaces only.<br/>No module reads another module's collections.]
```

### 1.4 Deployment Diagram

```mermaid
graph TB
    subgraph GCPGlobal[GCP — Global Project dotstrap-prod-global]
      AUTHD[Firebase Auth]
      MIDXD[Firestore: membership index]
      SMG[Secret Manager: signing keys]
    end

    subgraph GCPEU[GCP — europe-west3 dotstrap-prod-eu]
      LBEU[Cloud Load Balancer + API Gateway]
      COREEU[Cloud Run: dotstrap-core]
      CEEU[Cloud Run: conversation-engine min=1]
      AGEU[Cloud Run: ai-gateway min=1]
      FSEU[Firestore EU]
      SREU[Search Read Model EU]
      PSEU[Pub/Sub EU]
      BQEU[BigQuery EU dataset]
    end

    subgraph GCPIN[GCP — asia-south1]
      DOTS[... same shape ...]
    end
    subgraph GCPUS[GCP — us-central1]
      DOTS2[... same shape ...]
    end

    Users((Users)) --> LBEU
    LBEU --> COREEU
    Users --> CEEU
    COREEU --> AUTHD
    COREEU --> MIDXD
    AGEU --> SMG
    COREEU --> FSEU
    FSEU --> PSEU
    PSEU --> SREU
    PSEU --> BQEU
```

---

## 2. Domain

### 2.1 Entity-Relationship Diagram (ERD)

```mermaid
erDiagram
    ORGANIZATION ||--o{ WORKSPACE : owns
    ORGANIZATION ||--|| SUBSCRIPTION : "billed via"
    WORKSPACE ||--o{ PROFILE : publishes
    WORKSPACE ||--o{ MEMBERSHIP : has
    USER ||--o{ MEMBERSHIP : "belongs via"
    PROFILE ||--o{ SKILL : offers
    PROFILE ||--o{ VISITOR : "engaged by"
    VISITOR ||--o{ CONVERSATION : starts
    PROFILE ||--o{ CONVERSATION : receives
    SKILL ||--o{ CONVERSATION : "guides"
    CONVERSATION ||--o{ MESSAGE : contains
    CONVERSATION ||--o{ WORKITEM : "creates 0..*"
    WORKSPACE ||--o{ WORKITEM : owns
    WORKITEM ||--o{ TASK : "broken into"
    WORKITEM ||--o{ ATTACHMENT : has
    MESSAGE ||--o{ ATTACHMENT : has
    WORKITEM ||--o{ TIMELINE_ENTRY : "append-only"
    WORKSPACE ||--o{ NOTIFICATION : emits
    WORKSPACE ||--|| ANALYTICS_AGG : aggregates
    WORKITEM ||--o{ OUTBOX_EVENT : "emits (ADR-007)"

    ORGANIZATION {
      string organizationId PK
      string name
      string slug
      string regionId
      string plan
      string status
    }
    WORKSPACE {
      string workspaceId PK
      string organizationId FK
      string regionId
      string name
      string status
    }
    USER {
      string userId PK "global UID"
      string primaryEmail
      string status
    }
    MEMBERSHIP {
      string membershipId PK
      string userId FK
      string workspaceId FK
      string regionId
      string role
      string status
    }
    PROFILE {
      string profileId PK
      string workspaceId FK
      string username UK
      bool published
    }
    VISITOR {
      string visitorId PK
      string workspaceId FK
      string email
      string consentState
      timestamp consentAt
    }
    CONVERSATION {
      string conversationId PK
      string workspaceId FK
      string visitorId FK
      string profileId FK
      string skillId FK
      string status
    }
    MESSAGE {
      string messageId PK
      string conversationId FK
      string role
      string content
      timestamp ts
    }
    WORKITEM {
      string workItemId PK
      string workspaceId FK
      string conversationId FK
      string title
      string status
      string operationalState
      string lifecycleState
      string priority
      string assignee
      float confidenceScore
    }
    TASK {
      string taskId PK
      string workItemId FK
      string status
    }
    OUTBOX_EVENT {
      string eventId PK
      string aggregateId FK
      string eventName
      int eventVersion
      string regionId
      bool published
    }
```

### 2.2 Bounded Context Map

```mermaid
graph LR
    subgraph GlobalCtx[Global Contexts]
      IDCTX[Identity Context<br/>anchor + membership]
    end
    subgraph RegionalCtx[Regional Contexts — dotstrap-core]
      ORGCTX[Organization & Billing]
      WSCTX[Workspace]
      PRFCTX[Profile]
      SKLCTX[Skill]
      CONVCTX[Conversation]
      WICTX[Work Item ⭐ core]
      NOTCTX[Notification]
      ANACTX[Analytics]
      INTCTX[Integration]
      AUDCTX[Audit]
    end
    subgraph EdgeCtx[Edge Services]
      CECTX[Conversation Engine<br/>public]
      AGCTX[AI Gateway]
    end
    subgraph WebCtx[Presentation]
      MKTCTX[Marketing + Public Profile<br/>Next.js — ADR-006]
    end

    IDCTX -->|authN, claims| WSCTX
    CECTX -->|conversation API| CONVCTX
    CONVCTX -->|inference| AGCTX
    CONVCTX -->|qualified output| WICTX
    WICTX -->|events| NOTCTX
    WICTX -->|events| ANACTX
    WICTX -->|events| INTCTX
    MKTCTX -->|reads| PRFCTX
    MKTCTX -->|anon chat| CECTX
```

### 2.3 Aggregate Relationships

```mermaid
graph TB
    WI[Work Item — Aggregate Root]
    WI --> T[Tasks]
    WI --> TL[Timeline entries append-only]
    WI --> AT[Attachments]
    WI --> CM[Comments]
    WI --> AP[Approvals]
    WI --> OX[Outbox Events]
    CV[Conversation — Aggregate Root]
    CV --> MSG[Messages append-only]
    CV --> CVA[Attachments]
    note[Conversation creates/updates Work Items but does not own them.<br/>Invariant: Message⊂Conversation; Task⊂WorkItem; WorkItem⊂Workspace.]
```

### 2.4 Work Item State Mapping (M4)

```mermaid
stateDiagram-v2
    [*] --> Created
    Created --> Qualified
    Qualified --> Assigned
    Assigned --> Working
    Working --> Waiting
    Waiting --> Working
    Working --> Review
    Review --> Completed
    Completed --> Archived
    Archived --> [*]
```

Operational ↔ Lifecycle mapping (only valid combinations):

| Lifecycle State | Valid Operational States |
|---|---|
| Created | Open |
| Qualified | Open |
| Assigned | Open |
| Working | Open, Blocked |
| Waiting | Waiting, Blocked |
| Review | Open |
| Completed | Resolved, Closed |
| Archived | Closed |

---

## 3. Identity

### 3.1 Identity Resolution Sequence (ADR-001)

```mermaid
sequenceDiagram
    participant U as User
    participant MW as Client (Next.js/Flutter)
    participant GW as API Gateway
    participant AUTH as Firebase Auth (global)
    participant IDN as Identity Module
    participant MIDX as Membership Index (global)
    participant RGN as Regional dotstrap-core

    U->>MW: Login (Google/Apple/Email)
    MW->>AUTH: authenticate
    AUTH-->>MW: Firebase ID token (global UID)
    MW->>GW: exchange token
    GW->>IDN: resolve identity(UID)
    IDN->>MIDX: list memberships(UID)
    MIDX-->>IDN: [{workspaceId, regionId, role}]
    IDN-->>MW: workspace choices
    U->>MW: select workspace
    MW->>IDN: mint session(workspaceId)
    IDN-->>MW: platform JWT {sub, activeWorkspaceId, regionId, permissionClaims} (≤15m)
    MW->>GW: request + JWT
    GW->>GW: route by regionId claim
    GW->>RGN: authorized request (region-pinned)
    RGN-->>MW: data (regional)
```

### 3.2 Tenant Isolation Model (H3)

```mermaid
graph TB
    REQ[Authenticated Request<br/>JWT: workspaceId, regionId]
    SVC[Module Service Method]
    REPO[Tenant-Scoped Repository<br/>MANDATORY]
    GUARD{{Injects regionId + workspaceId<br/>on every query/write}}
    FS[(Firestore)]
    RULES[Firestore Security Rules<br/>defense-in-depth]
    CI[CI: cross-tenant isolation tests<br/>required gate]

    REQ --> SVC --> REPO --> GUARD --> FS
    FS -.enforced by.-> RULES
    REPO -.verified by.-> CI
    BAD[Direct datastore access] -.->|BLOCKED by import-lint| FS
```

### 3.3 Permission Model (M2)

```mermaid
graph LR
    ROLE[Role<br/>Owner/Admin/Manager/Operator/Viewer/Custom]
    PERM[Permission Set<br/>e.g. workitem.assign, billing.manage]
    JWT[Short-lived JWT<br/>embeds permission claims ≤15m]
    REQ[Request]
    SENS{Sensitive op?}
    RECHK[Re-verify vs Identity Module]

    ROLE --> PERM --> JWT --> REQ --> SENS
    SENS -->|yes| RECHK
    SENS -->|no| ALLOW[Authorize from claims]
```

---

## 4. AI

### 4.1 AI Gateway Diagram (ADR-004)

```mermaid
graph TB
    REQ[Inference Request<br/>+ workspace regionId]
    RES[Residency/Compliance Filter HARD]
    POL[Enterprise Policy Filter HARD]
    CAP[Task Capability Match]
    COST[Cost Optimizer]
    LAT[Latency Optimizer]
    FAIL[Failover within permitted pool]
    ALLOW[(Per-Region Provider Allowlist<br/>versioned config)]
    BUD[Budget + Cost Circuit Breaker — ADR-005]
    LLM[[Permitted Provider Endpoint]]
    LOG[Provenance Log:<br/>region, provider, endpointRegion,<br/>promptVer, skillVer, complianceFlag]

    REQ --> BUD --> RES
    ALLOW --> RES
    RES --> POL --> CAP --> COST --> LAT --> FAIL --> LLM
    LLM --> LOG
```

### 4.2 AI Routing Decision (ADR-004)

```mermaid
flowchart TB
    A[Request] --> B{Within budget?<br/>ADR-005}
    B -->|no| DEG[Degradation ladder]
    B -->|yes| C[Filter pool by regionId — HARD]
    C --> D{Any permitted provider?}
    D -->|no| DEG
    D -->|yes| E[Apply enterprise policy — HARD]
    E --> F[Pick best by capability→cost→latency]
    F --> G[Invoke + log provenance]
    DEG --> H[cheaper→cached→human-handoff→soft-block<br/>never cross-region content]
```

### 4.3 Prompt Lifecycle (G4)

```mermaid
graph LR
    AUTH[Author Prompt<br/>versioned]
    EVAL[Evaluate vs Golden Dataset<br/>Appendix E owner]
    GATE{Meets/exceeds baseline?}
    STAGE[Staged rollout behind flag]
    PROD[Production promoted<br/>promptVersion pinned]
    MON[Monitor: accuracy, confidence,<br/>escalation, cost]
    RB[Rollback to prior version]

    AUTH --> EVAL --> GATE
    GATE -->|no| AUTH
    GATE -->|yes| STAGE --> PROD --> MON
    MON -->|regression| RB
```

### 4.4 AI Evaluation Lifecycle (G4)

```mermaid
graph TB
    DS[Golden Datasets<br/>versioned in repo/GCS]
    CASES[Cases: intents, edge, adversarial,<br/>multilingual, incomplete]
    RUN[Run candidate prompt/model]
    METRICS[Metrics: intent accuracy, completeness,<br/>validation success, WI quality,<br/>escalation rate, hallucination]
    BASE[Compare to baseline]
    PROMOTE{Outperforms baseline?}
    DS --> RUN
    CASES --> RUN
    RUN --> METRICS --> BASE --> PROMOTE
    PROMOTE -->|yes| SHIP[Promote]
    PROMOTE -->|no| REJECT[Reject]
```

---

## 5. Events

### 5.1 Event Taxonomy

```mermaid
graph TB
    ROOT[Domain Event]
    ROOT --> PLAT[Platform]
    ROOT --> BUS[Business]
    ROOT --> AI[AI]
    ROOT --> SEC[Security]
    ROOT --> BILL[Billing]
    ROOT --> PERF[Performance]
    BUS --> B1[WorkItemCreated/Assigned/Completed]
    BUS --> B2[ConversationStarted/Completed]
    AI --> A1[ModelSelected, AiBudgetExceeded, CostBreakerTripped]
    SEC --> S1[LoginSucceeded, RoleUpdated, AbuseChallengeIssued]
    BILL --> BL1[InvoicePaid, SubscriptionUpgraded]
```

### 5.2 Transactional Outbox Sequence (ADR-007)

```mermaid
sequenceDiagram
    participant SVC as Work Item Module
    participant FS as Firestore (txn)
    participant TRG as Outbox Relay (Cloud Function)
    participant PS as Pub/Sub (ordered by aggregateId)
    participant IDX as Search Indexer
    participant BQ as BigQuery
    participant NOT as Notification

    SVC->>FS: TXN { write WorkItem; write Timeline; write OutboxEvent }
    FS-->>SVC: commit (atomic)
    FS-->>TRG: trigger on OutboxEvent create
    TRG->>PS: publish(event, orderingKey=aggregateId)
    TRG->>FS: mark OutboxEvent.published=true
    PS-->>IDX: deliver (at-least-once)
    IDX->>IDX: dedupe by eventId (idempotent)
    PS-->>BQ: deliver
    PS-->>NOT: deliver
    Note over PS: DLQ + exponential backoff on failure
```

### 5.3 Event Flow

```mermaid
graph LR
    WI[Work Item write] --> OX[Outbox]
    OX --> RLX[Relay] --> PS{{Pub/Sub}}
    PS --> IDX[Search Read Model]
    PS --> BQ[BigQuery]
    PS --> NOT[Notifications]
    PS --> INT[Integrations]
    PS --> AUTO[Automation Engine<br/>loop-guarded H5]
    PS --> AUD[Audit]
    PS --> DLQ[(Dead Letter Queue)]
```

### 5.4 Event Versioning Policy

```mermaid
graph TB
    A[Change to event payload]
    A --> B{Backward compatible?<br/>additive field}
    B -->|yes| C[Same eventName, bump minor,<br/>consumers ignore unknown fields]
    B -->|no| D[New eventVersion + ADR<br/>dual-emit during deprecation window]
    D --> E[Consumers migrate]
    E --> F[Retire old version]
```

---

## 6. Data

### 6.1 Data Classification Matrix

```mermaid
graph TB
    subgraph Global[Global — low sensitivity]
      G1[UID, email, auth providers, MFA]
      G2[Membership pointers]
    end
    subgraph RegionalPII[Regional — PII / regulated]
      R1[Visitor name/email/phone/company]
      R2[Conversation content / Messages]
      R3[Attachments]
    end
    subgraph RegionalOps[Regional — operational]
      O1[Work Items, Tasks, Timeline]
      O2[Analytics aggregates]
    end
    subgraph Derived[Derived — must honor erasure]
      D1[Search Read Model]
      D2[BigQuery]
      D3[Backups]
    end
    R1 --> D1
    R2 --> D2
    O1 --> D1
    O1 --> D2
```

### 6.2 Data Lifecycle & Right-to-Erasure (G6)

```mermaid
sequenceDiagram
    participant REQ as Erasure Request
    participant IDN as Identity Module
    participant CORE as Regional dotstrap-core
    participant FS as Firestore
    participant IDX as Search Read Model
    participant BQ as BigQuery
    participant BK as Backups

    REQ->>IDN: erase(subject)
    IDN->>CORE: cascade per regionId
    CORE->>FS: soft-delete then purge (policy window)
    CORE->>IDX: delete projections (eventId tombstone)
    CORE->>BQ: delete/anonymize partitions
    CORE->>BK: mark for crypto-shred on rotation
    CORE-->>IDN: completion + audit record
```

### 6.3 Consent Lifecycle (M6)

```mermaid
stateDiagram-v2
    [*] --> NoConsent
    NoConsent --> Consented: capture(purpose,version,ts)
    Consented --> Withdrawn: withdraw()
    Consented --> Expired: expiry reached
    Withdrawn --> Consented: re-consent()
    Expired --> Consented: re-consent()
    Withdrawn --> [*]: minimize/erase
```

### 6.4 Backup & Restore Strategy

```mermaid
graph TB
    FS[(Firestore)] -->|PITR 7d + daily export| BKP[(Regional Backups encrypted)]
    ST[(Cloud Storage)] -->|versioned + lifecycle| BKP
    BKP --> TEST[Quarterly restore test]
    TEST --> VERIFY[Verify RTO/RPO targets<br/>Tier-1: RPO≤15m RTO≤1h]
    BKP -.region-resident.-> COMPLIANCE[Residency preserved]
```

---

## 7. Security

### 7.1 Threat Model (STRIDE, key surfaces)

```mermaid
graph TB
    subgraph Boundaries[Trust Boundaries]
      TB1[Public Internet → Conversation Engine]
      TB2[Client → API Gateway]
      TB3[core → ai-gateway → Providers]
      TB4[Workspace ↔ Workspace tenant boundary]
    end
    T_S[Spoofing → JWT validation, MFA]
    T_T[Tampering → TLS1.3, signed webhooks, immutable audit]
    T_R[Repudiation → immutable audit logs]
    T_I[Info Disclosure → tenant isolation H3, AI residency ADR-004]
    T_D[DoS / cost bomb → ADR-005 budgets, rate limits, circuit breaker]
    T_E[Elevation → RBAC, least privilege, server-side re-check]
    TB1 --> T_D
    TB1 --> T_I
    TB2 --> T_S
    TB3 --> T_I
    TB4 --> T_I
    TB4 --> T_E
```

### 7.2 Trust Boundaries

```mermaid
graph LR
    PUB((Public/Anon)) ==>|boundary 1| CE[conversation-engine]
    CE ==>|boundary 2| AG[ai-gateway]
    AG ==>|boundary 3| LLM[[Providers region-permitted]]
    AUTHU((Authenticated)) ==>|boundary 4| GW[API Gateway]
    GW ==>|boundary 5| CORE[dotstrap-core]
    CORE ==>|boundary 6 tenant| FS[(Firestore)]
```

### 7.3 Security Checklist (per feature — Definition of Done)

- Input validated at boundary; output sanitized.
- Every query goes through the tenant-scoped repository (H3).
- AuthZ enforced server-side; permission claims verified for sensitive ops (M2).
- No secret in code/config; secrets from Secret Manager, 90-day rotation (M5).
- PII fields classified and residency-pinned (Appendix D).
- Events emitted via outbox with versioned schema (ADR-007).
- Abuse controls applied if the surface is public (ADR-005).
- Audit record for security-sensitive actions.
- Cross-tenant isolation test added to CI (H3).

---

## 8. Reliability

### 8.1 Failure Mode Matrix (excerpt — full in Appendix F)

| Component | Failure | Detection | Mitigation | Recovery |
|---|---|---|---|---|
| AI provider | Endpoint down/timeout | Gateway health + latency SLI | Failover within permitted pool; degrade ladder (ADR-005) | Retry alt permitted provider |
| Outbox relay | Function crash mid-publish | Unpublished outbox age alert | Idempotent republish + scheduled reconciler | Replay unpublished |
| Search read model | Index lag/outage | Lag metric > 5s alert | Fall back to Firestore native filters (reduced) | Rebuild from event replay |
| Firestore | Regional degradation | Availability SLI | Retries, circuit breaker | PITR restore (RPO≤15m) |
| Conversation engine | Traffic spike/abuse | Rate/cost metrics | Budgets, rate limit, bot challenge (ADR-005) | Circuit breaker → capture-contact |
| Automation engine | Runaway loop | Depth/counter breach (H5) | Park in DLQ, alert, escalate | Manual/aut. reset |
| Pub/Sub consumer | Poison message | DLQ depth alert | DLQ + backoff | Replay after fix |

### 8.2 RTO / RPO Matrix (H9)

| Tier | Services | RPO | RTO |
|---|---|---|---|
| Tier-1 | Identity, Work Item, Conversation, AI Gateway | ≤ 15 min | ≤ 1 hour |
| Tier-2 | Notification, Analytics, Search read model, Integration | ≤ 1 hour | ≤ 4 hours |
| Tier-3 | Reporting/export, non-critical batch | ≤ 24 hours | ≤ 24 hours |

### 8.3 SLO / SLI / Error Budget

```mermaid
graph TB
    SLI[SLIs: availability, P95 latency,<br/>error rate, event lag, AI success rate]
    SLO[SLOs: 99.9% avail, P95 API<300ms,<br/>API success 99.95%, event lag<5s]
    EB[Error Budget = 1 - SLO]
    POL{Budget exhausted?}
    FREEZE[Freeze non-critical releases<br/>to that service — G3]
    SHIP[Normal release cadence]
    SLI --> SLO --> EB --> POL
    POL -->|yes| FREEZE
    POL -->|no| SHIP
```

---

## 9. Platform & Operations

### 9.1 Service Extraction Decision (ADR-003)

```mermaid
flowchart TB
    M[Module in dotstrap-core] --> Q{Meets ≥2 criteria?}
    Q -->|Independent scaling| Y
    Q -->|Conflicting deploy cadence| Y
    Q -->|Distinct security boundary| Y
    Q -->|Dedicated owning team| Y
    Y{≥2 true?} -->|yes| EXTRACT[Write ADR → extract to own Cloud Run service]
    Y -->|no| KEEP[Keep in monolith]
```

### 9.2 Observability Architecture

```mermaid
graph LR
    SVC[Every service/module] --> LOG[Structured Logs<br/>reqId,traceId,regionId,workspaceId]
    SVC --> MET[Metrics: RED + business]
    SVC --> TRC[Distributed Traces<br/>traceId across core/ce/ag]
    LOG --> OPS[Cloud Logging]
    MET --> MON[Cloud Monitoring]
    TRC --> TRACE[Cloud Trace]
    MON --> ALERT[Alerting: Critical/High/Med/Low]
    ALERT --> ONCALL[On-call + Runbooks]
```

### 9.3 API Versioning

```mermaid
graph LR
    V1[/api/v1/*] -->|additive changes| V1
    V1 -->|breaking change + ADR| V2[/api/v2/*]
    V2 --> DEP[Deprecate v1 with window + migration guide]
    DEP --> RET[Retire v1]
```
