# AI Engineering Standards

## Metadata
| Field | Value |
|---|---|
| Purpose | Safe, evaluable, cost-bounded AI behavior |
| Owner | AIE |
| Applies To | `ai-gateway`, `conversation-engine` |
| When To Read | Before implementing any AI provider integration, prompt, or eval |
| When To Update | When a new provider is added, or a safety incident occurs |
| Related ADRs | ADR-004 (residency-first routing), ADR-005 (anonymous abuse controls) |
| Related Standards | SECURITY.md (secrets, threat model), FINOPS_OPERATIONS.md (cost guardrails) |
| Review Frequency | Every phase that touches `ai-gateway`/`conversation-engine`, and after any provider incident |

This document extends ADR-004/005 with concrete, checklist-grade standards —
it does not replace or restate the ADRs.

## Provider Integration
- Only `services/ai-gateway/src/providers` may call an AI provider SDK
  (frozen, `MEMORY.md`) — this file defines *how* that call must behave.
- Residency filter runs **before** cost/latency routing on every request
  (ADR-004) — a region with zero compliant providers fails closed, never
  falls back to a non-compliant region.
- Provider failover: if the primary provider for a region errors or times
  out, retry once against a documented backup provider for that region if
  one is configured; otherwise fail closed with a clear user-facing message
  (ties to RELIABILITY_SRE.md "graceful degradation").

## Prompt & Injection Safety
- Treat all user input (especially on the anonymous `conversation-engine`
  surface) as untrusted when constructing prompts — never directly
  concatenate raw user input into a system prompt without a delimiter/
  escaping strategy.
- System prompts and instructions are never fully determined by user input;
  maintain a clear separation between system instructions and user content.
- Log prompt/response pairs only in a PII-scrubbed form (ties to
  PRIVACY_COMPLIANCE.md) for eval and abuse-review purposes.

## Evaluation
- Before any prompt/model change ships, run it against a small fixed eval set
  (even 10-20 representative conversation examples is enough at MVP) to catch
  obvious regressions — this does not need to be a large infrastructure
  investment yet.
- Track a basic quality signal (thumbs up/down or equivalent) from the first
  authenticated conversation feature, feeding `FINOPS_OPERATIONS.md`
  analytics conventions.

## Abuse & Cost Controls (anonymous surface)
- Rate limiting, bot-challenge, and circuit breaker are **launch-blocking**
  for `conversation-engine` (ADR-005, RISK_REGISTER R-003) — not optional
  hardening to add later.
- Every AI request has a hard per-request token/cost ceiling; requests
  exceeding it are rejected before reaching the provider, not after.

## Example: Minimum AI-Safety Bar for a New AI Feature
```
1. Provider call only via ai-gateway/src/providers.
2. Residency check passes before any cost/latency routing decision.
3. User input never directly concatenated into a system-level instruction.
4. Per-request cost ceiling enforced before the provider call.
5. If anonymous-accessible: rate limit + circuit breaker verified under load.
```

## Risks if Ignored
Prompt injection leading to unsafe outputs; unbounded cost from a single
abusive session; residency violations creating regulatory exposure in `eu`/
`in`.
