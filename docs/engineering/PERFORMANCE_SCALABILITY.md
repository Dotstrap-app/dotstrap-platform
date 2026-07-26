# Performance Engineering & Scalability

## Metadata
| Field | Value |
|---|---|
| Purpose | Set measurable performance targets and avoid premature-scale over-engineering |
| Owner | PLT |
| Applies To | `core`, `ai-gateway`, `conversation-engine`, `apps/web` |
| When To Read | Before optimizing anything, or before a load test |
| When To Update | When a budget is missed, or a scale assumption changes |
| Related ADRs | none directly |
| Related Standards | RELIABILITY_SRE.md (SLOs), CLIENT_STANDARDS.md (caching) |
| Review Frequency | Before Beta, and before any milestone with expected traffic growth |

Consolidates: Performance Engineering, Scalability.

## Performance Budgets
| Surface | Budget |
|---|---|
| `apps/web` Largest Contentful Paint | < 2.5s (p75) |
| `core` API p95 latency | 500ms (see RELIABILITY_SRE.md SLOs) |
| `ai-gateway` provider round-trip | provider-dependent; track separately per provider |
| `conversation-engine` first-token latency | < 2s for streaming responses |

- Set budgets **now** (even without measurement) so there is something to
  regress against; measure and refine once real traffic exists.

## Scalability Posture
- Cloud Run autoscaling handles horizontal scale for all three deployables by
  default — no custom autoscaling logic needed at MVP/Beta.
- Firestore scales per-collection; the tenant-scoped repository design
  (Principle 6) already avoids the most common hot-partition mistake
  (global unsharded counters) — confirm this holds before GA traffic.
- Defer: read replicas, multi-region active-active, custom load balancers —
  none of these are needed before demonstrated scale pressure. Do not
  pre-build them (this is a deliberately **Redundant-for-current-stage**
  category per the Engineering Readiness Review).

## Load Testing
- Required before any public deploy of `conversation-engine` (anonymous
  surface, abuse-prone — ties to RISK_REGISTER R-003): confirm rate limiting
  and circuit breaker actually trigger under burst load, not just in theory.
- Not required for `core`/`ai-gateway` before MVP; add before GA.

## Example: Performance Regression Check (add once measurable)
```
- [ ] p95 latency within budget on the affected endpoint
- [ ] No new N+1 repository calls introduced
- [ ] Bundle size delta reviewed for apps/web if the change touches client code
```

## Risks if Ignored
No baseline means no way to detect regressions; premature scale
infrastructure wastes engineering time the startup doesn't have yet;
un-load-tested abuse controls fail exactly when they're needed most.
