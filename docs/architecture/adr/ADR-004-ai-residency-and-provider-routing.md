# ADR-004 — AI Residency & Provider Routing

- Status: Accepted (ratified by ARB, 2026-07-24)
- Date: 2026-07-24
- Deciders: Architecture Review Board (Final Authority)
- Supersedes: Constitution Ch. 8.7 (region as optimization input only)
- Related: ADR-001, ADR-003, ADR-005
- ARB Finding: C4 (Critical) — Accept

---

## Purpose
Guarantee that AI inference honors the same data-residency and compliance promises the platform
makes for stored data, by making region a hard routing constraint in the AI Gateway.

## Context
The platform sells regional data residency (Ch. 3.17, 11.4, 14.22). The AI Gateway routes across
providers (Claude, GPT, Gemini, open-source) using cost/latency/quality/region as **inputs**
(Ch. 8.7) — region is not a hard constraint. Consequently an EU-resident visitor's conversation
content (which contains PII) could be sent to a US-hosted model endpoint, breaking the residency
promise made elsewhere in the same document. This is both an internal contradiction and a legal
exposure (GDPR/DPDP).

## Problem Statement
How does the AI Gateway remain model-agnostic and cost-optimized while guaranteeing that prompt
content never leaves the workspace's compliance region?

## Decision
Region/compliance is a **hard, first-evaluated constraint** in the AI Gateway's model selection:

1. **Residency-first routing.** For every inference request, the Gateway first filters the provider
   pool to endpoints permitted for the workspace's `regionId` and compliance policy. Cost, latency,
   and quality are optimized **only within** that permitted pool.
2. **Per-region provider allowlist.** Each region defines an allowlist of provider **endpoints** with
   contractual data-processing terms valid for that region (e.g., EU workspaces → EU-hosted model
   endpoints or providers under an EU DPA / zero-retention agreement). The allowlist is configuration,
   versioned and audited.
3. **No cross-region fallback of content.** If no permitted provider is available, the Gateway
   degrades within the region (cheaper permitted model → cached response where valid → human-handoff
   mode) rather than routing content to a non-permitted region. Fallback never crosses the residency
   boundary.
4. **Zero/limited retention with providers.** Provider integrations use no-training / zero-retention
   API modes where offered; this is a procurement requirement recorded per provider in the allowlist.
5. **Full request provenance.** Every inference logs `regionId`, provider, endpoint region, prompt
   version, skill version, and a residency-compliance flag (Ch. 8.23) for audit.
6. **Enforcement point.** The `ai-gateway` service (ADR-003) is the sole enforcement point; no
   application/module may call a provider directly (Engineering Principle 9).

### Routing precedence
```
1. Residency / compliance filter        (HARD — cannot be overridden)
2. Enterprise policy / approved models   (HARD per workspace policy, Ch. 18.11)
3. Task-type capability match            (soft)
4. Cost                                  (soft)
5. Latency                               (soft)
6. Availability / failover               (soft, within permitted pool)
```

## Alternatives Considered
1. **Region as an optimization input (status quo).** Rejected: permits residency violations.
2. **Single global provider for all regions.** Rejected: cannot satisfy EU/regulated residency and
   concentrates vendor risk (violates Ch. 2.13 provider independence).
3. **Self-hosted open-source models in every region.** Deferred: viable future option for strict
   residency, but operationally heavy for MVP; the allowlist model accommodates it later.

## Trade-offs
- (+) Residency promise becomes true and auditable; unblocks EU and regulated customers.
- (+) Preserves model-agnostic architecture — only the *eligible pool* is constrained.
- (−) EU workspaces may have fewer/pricier eligible models → marginally higher cost/latency in EU.
  Accepted as the cost of compliance.
- (−) Requires maintaining per-region provider allowlists and DPAs.

## Consequences
- Ch. 8.7 gains a hard residency constraint; Ch. 14.22–14.23 cross-reference the AI residency
  guarantee; the threat model adds an "AI data exfiltration via provider region" entry.
- The AI Gateway configuration (allowlist) is a governed artifact requiring security review to change
  (Ch. 14.35).

## Migration Strategy
None now. Adding a new provider/region later is an allowlist change plus a DPA, not a code change.

## Implementation Notes
- Allowlist schema: `{ regionId, provider, endpointRegion, capabilities[], retentionMode,
  dpaReference, enabled, version }`.
- Requests carry the resolved `regionId` from the workspace JWT (ADR-001); the Gateway never infers
  region from network origin.
- Cache keys for response caching (Ch. 8.24) are region-partitioned to avoid cross-region content
  reuse.

## Future Evolution
- Bring-Your-Own-AI (Ch. 18.35) and customer-managed model endpoints extend the allowlist per
  workspace at Enterprise Stage.
- Regional self-hosted open-source inference for strict-residency customers.

## Affected Chapters
8.5, 8.7, 8.13, 8.22–8.24, 14.22–14.23, 18.11.
