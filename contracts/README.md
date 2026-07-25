# Contracts (dotstrap-contracts)

> Part of the Dotstrap monorepo. Implements the FROZEN Architecture Package.
> This folder is an engineering skeleton — no business logic yet.

The single source of truth for north-south APIs and domain events.
Consumed by services, apps, and generated clients.

- `openapi/` — OpenAPI 3.1 specs per bounded context.
- `events/` — versioned event envelope + JSON Schema registry (ADR-007, Appendix E).
- `errors/` — Error Catalog (Appendix F).

Breaking changes require an ADR + deprecation window (Principle 12).

---
_Do not modify architecture here. Source of truth: `docs/architecture/`._
