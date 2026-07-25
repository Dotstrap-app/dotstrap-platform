# Tenant-Scoped Repository (Principle 6/7, H3)

> Part of the Dotstrap monorepo. Implements the FROZEN Architecture Package.
> This folder is an engineering skeleton — no business logic yet.

The ONLY place allowed to touch Firestore/Storage directly. Injects regionId +
workspaceId on every read/write. All modules persist through this layer.
TODO(PLT): implement in Phase 1.

---
_Do not modify architecture here. Source of truth: `docs/architecture/`._
