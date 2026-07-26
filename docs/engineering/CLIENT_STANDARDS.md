# Client Engineering Standards (Web + App)

## Metadata
| Field | Value |
|---|---|
| Purpose | Consistent, resilient, inclusive behavior across `apps/web` and `apps/app` |
| Owner | WEB+APP |
| Applies To | `apps/web` (Next.js), `apps/app` (Flutter) |
| When To Read | Before building offline behavior, caching, a new UI surface, or client-server networking |
| When To Update | When a retry/backoff policy, offline strategy, or accessibility target changes |
| Related ADRs | ADR-006 (web+app share tokens only, not components) |
| Related Standards | API_DATA_STANDARDS.md (contract shapes), PERFORMANCE_SCALABILITY.md |
| Review Frequency | Every phase that introduces a new client surface |

Consolidates: Networking, Offline-first Design, Synchronization, Caching,
Accessibility, Internationalization.

## Networking
- Standard retry policy for client calls to `core`/`ai-gateway`: exponential
  backoff, max 3 attempts, jittered, only on idempotent requests or explicit
  retry-safe operations.
- Timeout budget: 5s default for interactive requests, 30s for AI-backed
  requests (surface a loading/streaming state, never a silent hang).
- Never retry a request that could double-create a Work Item — mutating
  requests must be idempotent (client-generated idempotency key) before a
  retry policy is applied to them.

## Offline-first Design (apps/app)
- Define behavior explicitly per feature: **read-only-offline** (cached data
  visible, no writes) vs **queue-and-sync** (writes queued locally, synced on
  reconnect). Work Item creation/edits use queue-and-sync; anything
  AI-generated (conversation replies) is online-only.
- Every queued local write carries a client-generated idempotency key so a
  retried sync never double-applies.

## Synchronization
- Conflict resolution default: **last-write-wins by server timestamp**, with
  the losing client-side edit surfaced to the user (never silently dropped
  without notice) — upgrade to field-level merge only if a specific feature
  demonstrably needs it (do not build merge logic speculatively).

## Caching
- `apps/web`: CDN caching for static assets; no caching of authenticated API
  responses without explicit cache-control review.
- `apps/app`: in-memory + local-disk cache for read paths (Profile, Work Item
  list) with a short TTL; always show cached data with a "syncing" indicator
  rather than a blank/loading screen when a cache hit exists.
- No premature server-side cache layer (e.g. Redis) — add only when a
  measured latency/cost problem justifies it (PERFORMANCE_SCALABILITY.md).

## Accessibility
- Target: WCAG 2.1 AA for `apps/web`; Flutter's built-in semantics/accessibility
  widgets used consistently for `apps/app` (screen-reader labels, sufficient
  contrast, focus order).
- Accessibility is cheapest to build in from the start of each UI surface —
  do not defer to a pre-GA retrofit pass.

## Internationalization
- All user-facing strings extracted (never hard-coded inline) from the first
  UI component written, even if only one locale ships initially — this is the
  cheap-now, expensive-later decision that unlocks `eu`/`us`/`in` launches
  without a rewrite.
- Date/time/number formatting via locale-aware libraries, never manual string
  formatting.

## Example: Feature Client Checklist
```
- [ ] Retry/timeout policy applied per "Networking" above
- [ ] Offline behavior explicitly chosen (read-only vs queue-and-sync)
- [ ] Strings extracted, not hard-coded
- [ ] Accessibility: labels, contrast, focus order checked
- [ ] Cache behavior documented if any data is cached client-side
```

## Risks if Ignored
Retrofitting i18n/accessibility after many components exist is a large,
error-prone rewrite; unbounded retries can duplicate Work Items; silent
conflict resolution erodes user trust in data integrity.
