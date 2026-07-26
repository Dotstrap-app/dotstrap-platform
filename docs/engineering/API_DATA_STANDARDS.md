# API & Data Engineering Standards

## Metadata
| Field | Value |
|---|---|
| Purpose | Keep contracts stable, versioned, and evolvable across 3 deployables + 2 apps |
| Owner | CORE |
| Applies To | `contracts/`, all `services/core` modules, `ai-gateway`, `conversation-engine` |
| When To Read | Before adding/changing an API endpoint, event schema, or Firestore collection shape |
| When To Update | When a versioning or migration pattern changes |
| Related ADRs | ADR-003 (module boundaries), ADR-007 (transactional outbox + versioned events) |
| Related Standards | SECURITY.md (input validation), TESTING_CI_CD.md (contract tests) |
| Review Frequency | Every phase (docs/execution/phases.md) that introduces a new module |

Consolidates: API Engineering, Data Engineering.

## API Engineering
- `contracts/` is the single source of truth for every API and event shape —
  no service may accept/emit a shape not defined there.
- **Versioning**: additive changes (new optional field) do not bump a version;
  breaking changes (removed/renamed field, changed semantics) require a new
  version and a documented deprecation window for the old one.
- **Deprecation policy**: minimum one full milestone of dual-support before a
  deprecated API/event version is removed; announce in `docs/project/CHANGELOG.md`.
- Every public-facing endpoint validates input against its `contracts/`
  schema at the boundary (ties to SECURITY.md "Secure Coding").
- Errors follow a consistent shape (`{ code, message, details? }`); never leak
  stack traces or internal identifiers to `apps/web`/`apps/app`.

## Data Engineering
- All persistence via the tenant-scoped repository in `platform-substrate`
  (Principle 6) — this standard exists to operationalize that architectural
  rule with concrete schema practices.
- Every Firestore collection has a documented schema version field; a schema
  change requires a migration note (even if the migration is "no backfill
  needed, new field defaults empty").
- Events are versioned and validated against `contracts/events/registry/`
  before publish (ADR-007); consumers must tolerate unknown *additive* fields
  (forward compatibility).
- Transactional outbox (ADR-007): every state change that must emit an event
  writes both in the same transaction — no "write then publish" two-step that
  can lose the event on crash (this is a critical regression-suite item, see
  `docs/project/TEST_PLAN.md`).

## Example: Adding a Field to an Existing Event (non-breaking)
```
1. Add the field as optional in contracts/events/registry/<event>.schema.json
2. Update the producer to populate it
3. Update consumers to read it defensively (undefined-safe)
4. No version bump needed — this is additive
5. Record in docs/project/CHANGELOG.md only if user-visible
```

## Risks if Ignored
Silent breaking changes across web/app/core; undocumented schema drift makes
future migrations risky; missing outbox discipline risks lost events under
crash (a launch-blocking-severity bug if it reaches production).
