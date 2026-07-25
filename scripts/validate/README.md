# Architecture Validation

> Part of the Dotstrap monorepo. Implements the FROZEN Architecture Package.
> This folder is an engineering skeleton — no business logic yet.

These scripts fail CI when the codebase drifts from the FROZEN architecture.
They are the automated conscience of the Engineering Principles.

| Script | Enforces |
|---|---|
| check-module-boundaries.mjs | ADR-003: modules use published interfaces only; AI SDKs only in ai-gateway |
| check-no-direct-datastore.mjs | Principle 6: persistence only via repository |
| check-event-schemas.mjs | ADR-007: events match the versioned schema registry |
| check-folder-structure.mjs | Every module has domain/application/infrastructure/interfaces/tests/documentation |
| index.mjs | Runs all of the above |

---
_Do not modify architecture here. Source of truth: `docs/architecture/`._
