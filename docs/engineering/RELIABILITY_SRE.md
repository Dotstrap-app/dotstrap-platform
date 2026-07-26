# Reliability Engineering & SRE Readiness

## Metadata
| Field | Value |
|---|---|
| Purpose | Define predictable failure behavior and how the team operates what it builds |
| Owner | PLT |
| Applies To | `core`, `ai-gateway`, `conversation-engine` |
| When To Read | Before a deployable takes real (non-emulator) traffic |
| When To Update | After an incident, or when an SLO target changes |
| Related ADRs | ADR-005 (abuse-control degradation ladder), ADR-007 (outbox reliability) |
| Related Standards | OBSERVABILITY_MONITORING.md (the signals SLOs are measured from) |
| Review Frequency | Before each milestone that adds public traffic |

Consolidates: Reliability Engineering, SRE Readiness, SLOs.

## Reliability Engineering
- Every deployable degrades gracefully under partial failure: `ai-gateway`
  unavailable => `core` surfaces a clear "AI temporarily unavailable" state,
  never a generic 500; `conversation-engine` under abuse load => circuit
  breaker + degradation ladder (ADR-005), never an unbounded queue.
- No single point of failure introduced without an explicit note in
  `docs/project/RISK_REGISTER.md`.

## SLOs (Service Level Objectives)
Set targets before public traffic, refine with real data after:

| Deployable | Availability target | p95 latency target |
|---|---|---|
| core | 99.5% (MVP) -> 99.9% (GA) | 500ms |
| ai-gateway | 99% (MVP) -> 99.5% (GA) | 3s (provider-dependent) |
| conversation-engine | 99% (MVP) -> 99.9% (GA) | 2s |

- SLOs are **targets to design against**, not commitments to publish
  externally until GA — internal use is enough at MVP/Beta.

## SRE Readiness
- Minimum on-call posture before public beta: one identified responder, a
  paging path for `error rate` alerts (OBSERVABILITY_MONITORING.md), and a
  runbook skeleton per deployable (even a one-page "check X, restart Y" is
  sufficient pre-GA).
- Incident postmortems are blameless and feed
  `docs/project/LESSONS_LEARNED.md` (an LL- entry) plus, if a durable fix
  emerges, a promotion into `docs/project/MEMORY.md` — this connects directly
  to EKOS's knowledge lifecycle.

## Example: Runbook Skeleton
```
# Runbook: <deployable> <symptom>
1. Confirm via dashboard: <link/metric>
2. Likely cause(s): <list>
3. Immediate mitigation: <steps>
4. Escalation: <who/when>
5. Postmortem: file an LL- entry within 48h
```

## Risks if Ignored
No clear signal for "is it actually broken"; incidents repeat because lessons
aren't captured; abuse traffic degrades the whole platform instead of just the
public surface (RISK_REGISTER R-003).
