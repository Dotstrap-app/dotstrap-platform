# Module: identity

> Part of the Dotstrap monorepo. Implements the FROZEN Architecture Package.
> This folder is an engineering skeleton — no business logic yet.

Global identity anchor consumption + membership resolution + claims (ADR-001).

**Owner:** IDN · **Deployable:** dotstrap-core (in-process module).

Layers (mandated for every module):
- `domain/` — entities, value objects, invariants (no I/O).
- `application/` — use cases / orchestration.
- `infrastructure/` — repository impls (via substrate), event handlers.
- `interfaces/` — published API this module exposes to others + HTTP handlers.
- `tests/` — unit + tenant-isolation + contract tests.
- `documentation/` — module docs (Principle 19).

Rules: writes only its own domain; other modules access it via `interfaces/`
only; persistence via the tenant-scoped repository (Principle 6); events via the
outbox (ADR-007).

---
_Do not modify architecture here. Source of truth: `docs/architecture/`._
