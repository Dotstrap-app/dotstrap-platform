# Risk Register

## Purpose
Tracks **future possible problems** before they become issues. Answers "What
might go wrong?" ISSUE_TRACKER is *now*; this is *might-happen*.

## What belongs ONLY here
Potential problems with probability, impact, mitigation, and contingency.

## What must NEVER be here
Current problems → ISSUE_TRACKER (a realized risk is marked here AND opened
there). Design rationale → DECISIONS.

## When to Update
Mutable. Add on identification; update status on mitigation; mark `Realized`
(and open an issue) when it materializes; mark `Retired` when no longer
relevant. Never delete — retired risks are history. Review Active risks each
milestone.

## Categories
Technical · Architecture · Infrastructure · Security · Operations · Business ·
Dependencies · Vendor

## Format
```
### R-XXX — <description>
- Category / Probability(Low|Med|High) / Impact(Low|Med|High|Critical)
- Status: Active | Mitigated | Realized | Retired · Owner · Review Date
**Description** / **Mitigation** / **Contingency Plan**
```

---

### R-001 — No permitted AI provider available in a launch region
- Category: Vendor · Probability: Medium · Impact: Critical
- Status: Active · Owner: AIE · Review: 2026-08-15
**Description** ADR-004 requires a hard residency filter; a region with zero
enabled providers cannot serve AI features.
**Mitigation** Track provider DPA/compliance per region ahead of GA; keep a
backup candidate per region.
**Contingency Plan** Delay GA for that region only; never fall back to a
non-compliant or cross-region provider (prohibited by ADR-004).

### R-002 — Tenant isolation bug in platform-substrate undetected
- Category: Security · Probability: Low · Impact: Critical
- Status: Active · Owner: PLT+SEC · Review: 2026-08-15
**Description** Every module depends on the shared repository; one bug = cross-
tenant leak platform-wide.
**Mitigation** Mandatory tenant-isolation CI gate (H3) before any module uses
the repo in prod; dedicated security review of the repository.
**Contingency Plan** Feature-flag kill-switch; incident runbook; append-only
audit trail to assess blast radius.

### R-003 — Anonymous surface abused before controls verified
- Category: Security · Probability: Medium · Impact: High
- Status: Active · Owner: AIE+SEC · Review: 2026-08-15
**Description** `conversation-engine` is public; launching before rate limiting/
circuit breaker/bot-challenge are load-verified invites cost abuse.
**Mitigation** Abuse controls launch-blocking (ADR-005); load-test sign-off
before any public deploy.
**Contingency Plan** Circuit breaker + degradation ladder auto-throttle; manual
feature-flag kill-switch.

### R-004 — Documentation drifts from reality as team scales
- Category: Operations · Probability: Medium · Impact: Medium
- Status: Active · Owner: PLT · Review: 2026-09-01
**Description** As contributors grow, sessions may skip the DIA checklist and
EKOS could drift from the code.
**Mitigation** DIA is part of Definition of Done (GOVERNANCE); PR template
references it; two docs (HISTORY, AI_HANDOFF) required every session.
**Contingency Plan** Periodic doc-audit session; add a CI lint that fails a PR
touching `services/` without a HISTORY append.

---
_Add new risks with the next sequential R-XXX. Never reuse retired IDs._
