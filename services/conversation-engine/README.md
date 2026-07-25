# conversation-engine (R6)

> Part of the Dotstrap monorepo. Implements the FROZEN Architecture Package.
> This folder is an engineering skeleton — no business logic yet.

Public, unauthenticated conversation surface (ADR-005). Enforces session/profile
budgets, sliding-window rate limits (IP+fingerprint+session), cost circuit breaker,
anomaly-triggered bot challenge, and the degradation ladder BEFORE any billable
inference. Calls ai-gateway for inference (never providers directly). min-instances>=1.

---
_Do not modify architecture here. Source of truth: `docs/architecture/`._
