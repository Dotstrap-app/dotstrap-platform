# Issue Tracker

## Purpose
Current engineering work items: bugs, enhancements, technical debt, refactors,
and known limitations. Answers "What's broken or pending right now?"

## What belongs ONLY here
Concrete, actionable items that exist NOW, with status and root cause.

## What must NEVER be here
Future possibilities → RISK_REGISTER. Rationale for a design → DECISIONS.
Retrospective insight → LESSONS_LEARNED.

## When to Update
Mutable. Add on discovery; update status through the lifecycle; fill root cause
+ solution + regression test before closing. Mark closed — do not delete.

## Relationship
A realized RISK becomes an issue here. A fixed bug may spawn a LESSON and a
CHANGELOG entry (if user-visible).

---

## Priority: P0 (drop everything) · P1 (major, no workaround) · P2 (workaround exists) · P3 (minor)
## Status: Open → Investigating → In Progress → Blocked → Ready for Testing → Testing → Resolved → Closed (also: Won't Fix, Duplicate)

## Format
```
### ISS-XXX — <Title>
- Type: Bug | Enhancement | Tech Debt | Refactor | Known Limitation
- Priority: P0..P3 · Severity: Critical|High|Medium|Low · Status: <status>
- Module: <area> · Owner: <team> · Created: <date> · Updated: <date>
**Root Cause** / **Solution** / **Files Affected** / **Regression Tests** / **Notes**
```

---

### ISS-001 — scripts/validate/*.mjs are stub validators (always pass)
- Type: Tech Debt · Priority: P2 · Severity: Medium · Status: Open
- Module: scripts/validate · Owner: PLT · Created: 2026-07-24 · Updated: 2026-07-26
**Root Cause** Skeleton generator emitted validators that `exit 0` since no code
exists to check.
**Solution** _Pending — implement real checks once platform-substrate + first
module exist._
**Files Affected** scripts/validate/check-*.mjs
**Regression Tests** _Add a fixture with an intentional violation once real._
**Notes** Tracked so it isn't forgotten when code lands.

### ISS-002 — No pinned devDependencies in root package.json
- Type: Tech Debt · Priority: P2 · Severity: Low · Status: Open
- Module: root · Owner: PLT · Created: 2026-07-24 · Updated: 2026-07-26
**Root Cause** Skeleton left `devDependencies` empty (`TODO(PLT)`).
**Solution** _Pending — pin eslint, typescript, vitest, prettier in Phase 1._
**Files Affected** package.json
**Regression Tests** N/A (tooling).
**Notes** Blocks wiring real CI/lint/test.

---
_Add new issues with the next sequential ISS-XXX. Never reuse IDs._
