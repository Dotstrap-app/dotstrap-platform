# Test Plan

## Purpose
The project's testing **strategy and coverage posture** — not individual tests
(those live in each module's `tests/` layer). Answers "What testing is expected,
and what's still untested?"

## What belongs ONLY here
Philosophy, coverage goals, per-area coverage status, test categories, critical
regression suite, pending test work.

## What must NEVER be here
Bug records → ISSUE_TRACKER. Individual test code → the module. 

## When to Update
Mutable. Update when philosophy/goals change, coverage materially shifts, a new
category is introduced, or the critical regression suite changes.

---

## Testing Philosophy
- Tenant-isolation tests are **mandatory** for any repository-touching module
  (H3 — required CI gate).
- Test through published `interfaces/`, not internals (ADR-003 alignment).
- Contract tests validate against `contracts/` (the source of truth).
- No test depends on a live AI provider — `ai-gateway` adapters are mocked.

## Coverage Goals
| Area | Target | Notes |
|---|---|---|
| packages/platform-substrate | ≥90% | Load-bearing; platform-wide blast radius |
| core modules (domain/application) | ≥80% | Business logic |
| core modules (infrastructure) | ≥60% | Mostly wiring |
| ai-gateway | ≥85% | Security/residency-critical |
| conversation-engine | ≥85% | Abuse controls launch-blocking |
| apps/web, apps/app | ≥60% | Prioritize a11y + critical flows |

## Module Coverage (skeleton stage — all 0%)
| Module | Unit | Integration | E2E | Status |
|---|---|---|---|---|
| platform-substrate/* | 0% | 0% | N/A | Not started |
| identity | 0% | 0% | 0% | Not started |
| workitem | 0% | 0% | 0% | Not started |
| ai-gateway | 0% | 0% | 0% | Not started |
| conversation-engine | 0% | 0% | 0% | Not started |

## Test Categories
- **Unit** — Vitest (TS, planned/unpinned), `flutter test` (Dart). Domain + use
  cases with mocked repo/eventbus.
- **Integration** — against `infra/emulators/firebase.json` (Firestore/PubSub/
  Auth); module↔module via interfaces.
- **E2E** — full flow (anonymous conversation → Work Item → notification).
- **Performance** — load-test conversation-engine abuse controls pre-launch.
- **Security** — STRIDE threat model per surface; secret + dependency scanning.

## Critical Regression Suite (never allowed to regress)
| Test | Why Critical | Status |
|---|---|---|
| Cross-tenant read/write denied by repository | H3 gate | Not written |
| Anonymous rate limit triggers under burst | ADR-005 | Not written |
| Region with no enabled AI provider fails closed | ADR-004 | Not written |
| Outbox event never lost on crash between write+publish | ADR-007 | Not written |

## Pending Tests
- [ ] Tenant-isolation harness (blocks platform-substrate).
- [ ] Event-schema compatibility wired to `check-event-schemas.mjs`.
- [ ] a11y harness for web + app (WCAG AA gate).

## Per-Feature Testing Checklist (Definition of Done)
- [ ] Unit tests for domain/application logic.
- [ ] Tenant-isolation test if repository is touched.
- [ ] Contract test if an API/event changes.
- [ ] Security checklist (`docs/templates/security/SECURITY_CHECKLIST.md`).
- [ ] Regression test added for any bug fixed (link ISS-XXX).

## Coverage Dashboard
- URL: _TBD_ · Last measured: _never (no tests yet)_
