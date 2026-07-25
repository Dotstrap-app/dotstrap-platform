# ai-gateway (R5)

> Part of the Dotstrap monorepo. Implements the FROZEN Architecture Package.
> This folder is an engineering skeleton — no business logic yet.

Sole enforcement point for AI provider access (ADR-004). Residency-first routing:
HARD residency/policy filter BEFORE cost/latency; no cross-region content fallback.
Holds provider secrets; per-region allowlist; provenance logging; budgets + cost
circuit breaker (ADR-005). min-instances>=1 (G8).

---
_Do not modify architecture here. Source of truth: `docs/architecture/`._
