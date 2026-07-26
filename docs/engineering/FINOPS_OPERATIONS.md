# Cost Engineering (FinOps), Analytics & Operational Readiness

## Metadata
| Field | Value |
|---|---|
| Purpose | Keep spend predictable and define what "ready to launch" concretely means |
| Owner | PLT |
| Applies To | All deployables (cost), `apps/web`/`apps/app` (analytics) |
| When To Read | Before enabling public/anonymous traffic; before a launch |
| When To Update | When a budget threshold, alert, or launch-checklist item changes |
| Related ADRs | ADR-005 (abuse => cost risk) |
| Related Standards | AI_ENGINEERING.md (per-request cost ceiling), RELIABILITY_SRE.md |
| Review Frequency | Before every public launch; monthly once live |

Consolidates: Cost Engineering (FinOps), Analytics conventions, Operational
Readiness.

## Cost Engineering (FinOps)
- Budget alerts configured **per deployable and per AI provider** before any
  anonymous traffic is enabled — this directly mitigates the abuse-driven
  cost risk in `docs/project/RISK_REGISTER.md` R-003.
- Cost attribution: every AI-gateway request tagged with `traceId` (see
  OBSERVABILITY_MONITORING.md) so spend can be traced back to a feature or
  abuse pattern, not just a monthly total.
- Set a hard monthly ceiling per environment (`staging`, `production`) with an
  automatic circuit-breaker action (not just an email alert) once the
  anonymous surface is live.

## Analytics Conventions
- Event naming: `<module>.<entity>.<action>` (e.g. `workitem.item.created`) —
  agree this convention **before** instrumentation begins, even though full
  analytics infrastructure is deferred to Beta (per the Engineering Readiness
  Review) so events aren't renamed later.
- No PII in analytics event payloads (ties to PRIVACY_COMPLIANCE.md
  classification table) — use internal IDs, not emails/names.

## Operational Readiness (go-live checklist)
Combine RELIABILITY_SRE.md's SLOs/runbooks and OBSERVABILITY_MONITORING.md's
alerting into one checklist before any public launch:
```
- [ ] SLOs defined for every deployable taking traffic (RELIABILITY_SRE.md)
- [ ] On-call responder identified; paging path tested
- [ ] Runbook exists for each deployable's top 3 likely failure modes
- [ ] Dashboards show request rate / error rate / latency / cost per deployable
- [ ] Budget alerts + hard cost ceiling configured (this file)
- [ ] Abuse controls load-tested if the surface is anonymous-accessible (AI_ENGINEERING.md)
- [ ] Rollback plan verified (TESTING_CI_CD.md)
- [ ] Privacy checklist passed if entering a regulated region (PRIVACY_COMPLIANCE.md)
```

## Risks if Ignored
Runaway cost from abuse traffic with no automatic circuit-breaker; ad-hoc,
inconsistent launches with no shared definition of "ready"; analytics event
taxonomy chaos once multiple modules start instrumenting independently.
