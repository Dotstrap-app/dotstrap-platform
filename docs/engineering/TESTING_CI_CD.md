# Testing Enforcement, CI/CD & DevOps

## Metadata
| Field | Value |
|---|---|
| Purpose | Turn docs/project/TEST_PLAN.md's strategy into an enforced, automated gate |
| Owner | PLT |
| Applies To | Every deployable, every PR |
| When To Read | Before wiring or changing any CI pipeline; before writing the first real validator |
| When To Update | When a new CI gate, coverage target, or deploy step is added |
| Related ADRs | none directly — operationalizes docs/project/TEST_PLAN.md |
| Related Standards | CODING_STANDARDS.md, SECURITY.md (secrets scan gate) |
| Review Frequency | Every milestone |

Consolidates: Testing Strategy enforcement, CI/CD, DevOps.

**Why this is P0:** `scripts/validate/*.mjs` are currently stub validators
that always pass (`docs/project/ISSUE_TRACKER.md` ISS-001). Wiring real CI is
one of the four items to do concurrently with the start of Phase 0.

## Testing Enforcement
- `docs/project/TEST_PLAN.md` owns *strategy* (what to test, coverage goals);
  this document owns *enforcement* (what blocks a merge).
- Merge-blocking gates from the first real PR: lint, typecheck, unit tests,
  the tenant-isolation regression test (once `platform-substrate` exists —
  H3 gate, ties to RISK_REGISTER R-002).
- Coverage thresholds enforced in CI per `TEST_PLAN.md`'s targets; a PR that
  drops coverage below threshold fails, not just warns.

## CI Pipeline (minimum viable, Phase 0)
```
on: pull_request
jobs:
  lint:      eslint + prettier --check + dart analyze
  typecheck: tsc --noEmit
  test:      vitest run --coverage (+ flutter test)
  validate:  scripts/validate/*.mjs (must be REAL checks, not stubs)
  secrets:   gitleaks (or equivalent) — see SECURITY.md
```
- Add `contract-test` and `tenant-isolation-test` jobs as soon as
  `contracts/` and `platform-substrate` respectively exist.

## CD / DevOps
- Deploys are pipeline-driven (Cloud Run + Terraform), never manual `gcloud`
  commands against a real environment once CI exists.
- Environments: `local` (emulators) -> `staging` -> `production`, promoted in
  that order; no direct-to-production deploys.
- Rollback plan required before first production deploy of any deployable:
  Cloud Run revision rollback is sufficient at MVP (no need for a fancier
  blue/green setup yet).

## Example: Definition of "CI is real" (closes ISS-001)
```
- [ ] check-module-boundaries.mjs fails on an intentional cross-module import
- [ ] check-event-schemas.mjs fails on an intentional schema violation
- [ ] Each validator has at least one fixture proving it can fail
```

## Risks if Ignored
Broken code merges to `main` undetected; tenant-isolation regressions ship to
production (R-002 realized); manual deploys are error-prone and unauditable.
