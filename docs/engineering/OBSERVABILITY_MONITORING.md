# Observability & Monitoring

## Metadata
| Field | Value |
|---|---|
| Purpose | Make system behavior debuggable and deviations visible, from day one |
| Owner | PLT |
| Applies To | All three deployables |
| When To Read | Before writing the first line of `platform-substrate` or any service code |
| When To Update | When a new signal type, alert, or dashboard convention is introduced |
| Related ADRs | ADR-007 (event flow needs to be traceable end-to-end) |
| Related Standards | RELIABILITY_SRE.md (what the signals feed into) |
| Review Frequency | Every milestone |

Consolidates: Observability, Monitoring.

**Why this is P0, not deferred:** structured logging and trace IDs are cheap
to add when a service is first written and expensive to retrofit once dozens
of call sites exist without them. This is one of the four items the
Engineering Readiness Review flagged as "do concurrently with Phase 0, not
after."

## Structured Logging
- Every log line is structured JSON: `{ timestamp, severity, service, module,
  traceId, tenantId?, message, ...context }` — never a bare string.
- **Never log secrets, tokens, or raw PII** (ties to SECURITY.md/
  PRIVACY_COMPLIANCE.md) — log the field's classification-safe representation
  (e.g. `userId`, not `email`).
- Log levels: `error` (needs attention now), `warn` (degraded but functioning),
  `info` (notable state change), `debug` (local dev only, stripped in prod
  builds).

## Tracing
- Every request/event carries a `traceId` generated at ingress (API gateway or
  event consumer) and propagated through every downstream call, including
  across the outbox (ADR-007) — this is what makes a cross-service bug
  debuggable at all.
- `ai-gateway` calls include the `traceId` in provider-call metadata (where
  the provider API allows) to correlate cost/latency back to the originating
  request.

## Metrics
- Minimum per-deployable metric set from first deploy: request rate, error
  rate, p50/p95/p99 latency, and (for `ai-gateway`) cost per request and
  provider-call latency.
- Business metrics (Work Items created, conversations started) are a
  `docs/engineering/FINOPS_OPERATIONS.md`/analytics concern, not this file's.

## Alerting
- Alert on symptom, not cause: "error rate > X% for 5 minutes", not
  "CPU > 80%" (cause-based alerts belong in a dashboard, not a page).
- Every alert has a linked runbook (even a one-line "check RISK_REGISTER
  R-003" is acceptable pre-GA) — an alert with no next action is noise.

## Example: Minimum Observability Bar for a New Service
```
1. Structured JSON logs with traceId on every line.
2. traceId propagated from ingress through every downstream call.
3. Request rate / error rate / latency metrics exported.
4. No secret or raw PII ever logged.
```

## Risks if Ignored
Undebuggable production issues once multiple services are involved; retrofitting
tracing after the fact requires touching every call site instead of one
middleware layer.
