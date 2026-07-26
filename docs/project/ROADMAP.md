# Project Roadmap

## Purpose
Where the project is going, in priority order. Answers "What are we building
next?" Future-facing; STATUS is the present.

## What belongs ONLY here
Phases, milestones, priorities, planned/deferred features, future ideas.

## What must NEVER be here
Present state → STATUS. Why a path was chosen → DECISIONS.

## When to Update
Mutable. Update when priorities re-order, a phase completes, or scope changes.
Mark completed items done — do not delete them (they show how priorities
evolved).

---

## Phases (detail: `docs/execution/phases.md`)
| # | Phase | Status |
|---|---|---|
| 0 | Foundations (infra, contracts, platform-substrate) | In Progress |
| 1 | Core service bootstrap | Not Started |
| 2 | Surfaces shell (web + app) | Not Started |
| 3 | Audit + security scaffolding | Not Started |
| 4 | Identity | Not Started |
| 5 | Organization | Not Started |
| 6 | Workspace | Not Started |
| 7 | Profile | Not Started |
| 8 | conversation-engine (abuse controls) | Not Started |
| 9 | ai-gateway (residency routing) | Not Started |
| 10 | Skill | Not Started |
| 11 | Work Item + Task (system of record) | Not Started |
| 12 | Inbox feature (app) | Not Started |
| 13 | Notification | Not Started |
| 14 | Analytics + Search-Indexer | Not Started |
| 15 | Billing | Not Started |
| 16 | Integration | Not Started |
| 17 | Audit hardening + threat modeling | Not Started |

## Milestones
| Milestone | Definition | Target |
|---|---|---|
| M0 | Foundations complete (see STATUS) | TBD |
| M1 | `core` live in one region, empty modules | TBD |
| M2 | Identity + Organization + Workspace end-to-end | TBD |
| M3 | Anonymous conversation live, abuse controls verified | TBD |
| M4 | Work Item system of record + Inbox usable | TBD |
| M5 | Notification + Analytics live | TBD |
| M6 | Billing + Integration live | TBD |
| M7 | GA readiness: security hardening, threat models | TBD |

## Priorities (ordered)
1. Unblock local dev (Phase 0 emulators + platform-substrate).
2. Boot one deployable (`core`) cleanly end-to-end.
3. Ship anonymous conversation surface (ADR-005 critical path).
4. Ship authenticated Work Item flow (core value).
5. Everything else (notifications, analytics, billing, integrations).

## Planned Features
- [ ] Local emulator suite fully scripted.
- [ ] Tenant-scoped repository enforcing `{regionId, workspaceId}`.
- [ ] Transactional outbox + idempotent consumers.
- [ ] Public Profile SSR (JSON-LD + OpenGraph).
- [ ] Anonymous conversation widget (rate limit + bot challenge).
- [ ] Work Item lifecycle (create → assign → complete) + Timeline.

## Deferred Features
| Feature | Reason | Revisit |
|---|---|---|
| Search-Indexer | Growth, not MVP | Post-M4 |
| SBOM in CI | Deferred to Growth (Exec §15) | M1 |
| Multi-provider AI arbitration | MVP uses one provider/region | Post-M3 |

## Future Improvements
- Sprint cadence + velocity once team scales.
- Module-boundary dependency-graph visualization.
- Per-region synthetic monitoring.
