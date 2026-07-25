# dotstrap-core (Modular Monolith, R4)

> Part of the Dotstrap monorepo. Implements the FROZEN Architecture Package.
> This folder is an engineering skeleton — no business logic yet.

The single MVP deployable containing the **15 bounded modules** as enforced
internal modules (ADR-003). Modules communicate via published interfaces + events
only — never shared datastore access. `platform/` wires the substrate; `modules/`
holds the domains.

---
_Do not modify architecture here. Source of truth: `docs/architecture/`._
