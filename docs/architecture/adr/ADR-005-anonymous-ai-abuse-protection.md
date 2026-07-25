# ADR-005 — Anonymous AI Abuse & Cost Protection

- Status: Accepted (ratified by ARB, 2026-07-24)
- Date: 2026-07-24
- Deciders: Architecture Review Board (Final Authority)
- Supersedes: Constitution Ch. 10.10 (bulleted "rate limiting/spam detection"), 8.24 (unenforced budget)
- Related: ADR-003, ADR-004
- ARB Finding: C5 (Critical) — Accept. **Launch-blocking.**

---

## Purpose
Prevent the public, unauthenticated AI Front Desk from being abused for unbounded LLM cost or
denial-of-service, while keeping the visitor experience frictionless ("AI feels invisible", Ch. 5.4).

## Context
Visitors converse with the AI Front Desk without an account (Ch. 10.11) — this is the core product
surface and the platform's largest variable cost (LLM tokens). The Constitution lists "Rate Limiting"
and "Spam Detection" as bullets (Ch. 10.10) and states "every request has a budget" (Ch. 8.24) with
no enforcement mechanism, enforcer, or breach behavior. A single public profile URL can be scripted
to generate unbounded spend or degrade availability.

## Problem Statement
How do we bound AI cost and prevent abuse on an intentionally anonymous surface without adding
friction (captchas, logins) to legitimate first-time visitors?

## Decision
Enforce **layered, mostly-invisible controls** at the `conversation-engine` and `ai-gateway`
(ADR-003), evaluated before any billable inference:

### 1. Budgets (hard, always on)
- **Per visitor session:** max messages and max cumulative tokens per session (configurable;
  defaults, e.g., 20 messages / N tokens). On breach → graceful wind-down: AI states it will hand
  off, creates a Work Item if enough is known, ends the session.
- **Per profile (rolling window):** daily message/token budget per public profile. On breach →
  the profile's Front Desk switches to **human-handoff-only / capture-contact mode** (collect
  name+email, create a Work Item, no further inference) until the window resets or the owner raises
  the limit.
- **Per profile cost circuit breaker:** if spend velocity exceeds a threshold, trip the breaker to
  capture-contact mode and alert the owner + platform SRE.

### 2. Rate limiting (hard, always on)
- Sliding-window limits keyed on a composite of **IP + device fingerprint + session token** at the
  Conversation Gateway. Tiered: anonymous visitor < authenticated user < enterprise API key
  (Ch. 12.25).

### 3. Bot / abuse detection (anomaly-triggered, not blanket)
- Legitimate first messages are **never** challenged. A challenge (e.g., Cloudflare Turnstile) is
  presented **only** on anomaly signals: burst rate, datacenter/VPN ASN, fingerprint churn, repeated
  budget exhaustion, or known-abusive patterns. This preserves the invisible-AI experience.

### 4. Content & injection safety (always on)
- Prompt-injection and content sanitization (Ch. 8.22, 10.28) run before inference; failures are
  rejected without consuming the model budget where possible.

### 5. Degradation ladder (breach behavior)
```
Normal  →  Cheaper permitted model  →  Cached/scripted responses  →
Human-handoff / capture-contact mode  →  Soft block (with retry-after)
```
Content routing during degradation never violates ADR-004 residency.

### Enforcement ownership
- `conversation-engine` owns session/rate/bot controls (public edge).
- `ai-gateway` owns token/cost budgets and the cost circuit breaker (billing edge).
- Both emit metrics + events (`AiBudgetExceeded`, `AbuseChallengeIssued`, `CostBreakerTripped`).

## Alternatives Considered
1. **Require login before chatting.** Rejected: destroys the frictionless front-desk value prop
   (Ch. 1.5, 5.4) and conversion.
2. **Blanket captcha on every visitor.** Rejected: friction on the primary conversion surface;
   contradicts "AI feels invisible."
3. **Rely on provider-side rate limits only.** Rejected: providers bill per token regardless; does
   not protect Dotstrap's margin or per-profile fairness.

## Trade-offs
- (+) Bounds worst-case cost and protects availability with minimal legitimate-user friction.
- (+) Degradation preserves lead capture even under attack (still creates Work Items).
- (−) Sophisticated distributed attackers may still consume budget up to per-profile caps; caps +
  circuit breaker bound the damage and alert operators.
- (−) Fingerprinting must respect privacy/consent (Appendix D consent lifecycle); use privacy-
  preserving signals only.

## Consequences
- Ch. 10.10 replaces bullets with concrete controls; Ch. 8.24 names enforcers and breach behavior;
  Ch. 14.20–14.21 reference anonymous-tier abuse detection.
- Budgets are configuration (per plan / per workspace), governed and versioned.
- New events added to the Event Catalog (Appendix E) and Error Catalog (Appendix F).

## Migration Strategy
None now. Budgets/thresholds are tunable configuration post-launch based on observed traffic.

## Implementation Notes
- Rate-limit and budget counters use a low-latency regional store (e.g., Memorystore/Redis) keyed by
  session/profile; counters are region-local.
- Device fingerprint uses privacy-preserving, consent-aware signals; no cross-site tracking.
- All thresholds emit metrics for FinOps dashboards (Appendix J) and per-workspace cost tagging.

## Future Evolution
- Reputation scoring per visitor/session; adaptive budgets by profile plan tier; ML-based abuse
  detection feeding the anomaly signal.

## Affected Chapters
8.24, 10.10, 10.11, 10.28, 12.25, 14.20–14.21.
