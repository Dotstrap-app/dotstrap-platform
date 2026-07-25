# Platform Substrate

> Part of the Dotstrap monorepo. Implements the FROZEN Architecture Package.
> This folder is an engineering skeleton — no business logic yet.

The load-bearing foundation every module inherits. Provides the tenant-scoped
repository, transactional outbox, event bus client, tenancy guard, and idempotent
consumer helpers (Principles 5/6/7; ADR-007).

**Owner:** PLT

Structure: `src/` (implementation), `test/` (unit), `docs/` (usage).

---
_Do not modify architecture here. Source of truth: `docs/architecture/`._
