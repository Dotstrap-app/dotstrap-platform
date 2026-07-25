# ADR-006 — Public Profile Rendering Strategy

- Status: Accepted (ratified by ARB, 2026-07-24)
- Date: 2026-07-24
- Deciders: Architecture Review Board (Final Authority)
- Related: ADR-003, ADR-005
- ARB Finding: H1 (High) — Accept with Modification

---

## Purpose
Resolve the tension between the Constitution's "Flutter for the entire application" mandate
(Ch. 2.11) and the accessibility/SEO/first-paint requirements of the public Profile page — the
platform's single most important interface (Ch. 5.26).

## Context
The Constitution mandates Flutter for the whole application including Web (Ch. 2.11, 13.4) and also
mandates WCAG AA + screen-reader support (Ch. 5.19, 13.25) and marketing-grade performance/SEO for
public surfaces (Ch. 4.33 Lighthouse ≥ 95; Ch. 5.30). Flutter Web accessibility and SEO — especially
under the CanvasKit renderer — have known gaps versus native HTML. The public Profile
(`dotstrap.com/username`) is simultaneously the product entry point AND a marketing/SEO/accessibility
surface, unlike the authenticated app.

## Problem Statement
Should the public Profile page be rendered by the Flutter application (consistency) or by the Next.js
platform (SEO/accessibility/first-paint), and how do we keep the Constitution's one-codebase-app
principle intact?

## Decision
1. **Keep Flutter for the authenticated application** (Dashboard, Inbox, Skills, Work Items,
   Analytics, Settings). The one-codebase, multi-platform mandate (Ch. 2.11) is preserved and is
   non-negotiable. Web uses the **HTML renderer by default** for accessibility, and accessibility
   becomes a tested acceptance gate (semantics annotations required in the Definition of Done).
2. **Render the public Profile page with Next.js** (the existing marketing stack), server-rendered
   for SEO, first-paint, and accessibility. The Profile page:
   - Server-renders profile metadata (name, headline, bio, skills, social links, structured
     data/JSON-LD) for SEO and screen readers.
   - Embeds the **AI Front Desk conversation** as a progressively-enhanced component that talks to
     the `conversation-engine` (ADR-003) under the anonymous abuse controls (ADR-005).
3. **Shared contract, not shared code:** the Profile page and the Flutter app consume the same
   backend APIs and the same design **tokens** (H2); the conversation widget is implemented against
   the same Conversation API contract on both platforms.

## Alternatives Considered
1. **Flutter Web for the Profile page (status quo).** Rejected: weaker SEO and first-paint on the
   most important acquisition surface; higher accessibility risk on a public, compliance-relevant page.
2. **Abandon Flutter, build the whole app in React/Next.js.** Rejected: forfeits Android/iOS/desktop
   code reuse — a far larger cost than the SEO/a11y benefit; contradicts the deliberate Ch. 2.11 bet.
3. **Pre-render Flutter Web via SSR shims.** Rejected: immature, high-complexity, still weaker than
   native HTML for SEO/a11y.

## Trade-offs
- (+) Best-in-class SEO/first-paint/accessibility on the acquisition surface.
- (+) Preserves Flutter's one-codebase advantage for the operational app.
- (−) The conversation widget is implemented twice (Next.js public + Flutter authenticated preview).
  Accepted: it is a small, well-bounded component against a shared API contract.
- (−) Two rendering stacks touch "the profile experience"; mitigated by shared API + tokens and clear
  ownership (marketing-web owns the public page; flutter-app owns the authenticated experience).

## Consequences
- Ch. 5.26 and Ch. 13.2 note the Profile page is a Next.js-rendered surface; Ch. 13.25 adds the
  Flutter Web a11y gate + HTML renderer default.
- The public Profile page inherits the marketing site's Lighthouse budgets (Appendix I).
- Bounded-context map (Appendix B) assigns the public Profile presentation to the marketing-web
  context, while Profile domain data remains owned by the Profile module in `dotstrap-core`.

## Migration Strategy
None now. If Flutter Web SEO/a11y reaches parity in the future, the Profile page could consolidate
onto Flutter — a reversible, contract-preserving change.

## Implementation Notes
- Profile pages are statically/incrementally rendered where possible (ISR) with live conversation
  hydrated client-side.
- JSON-LD structured data for person/organization; canonical URLs; per-profile OpenGraph.
- The conversation component is a shared TypeScript package within the marketing app; it is NOT
  shared with Flutter (H2 — only tokens/contracts are shared).

## Future Evolution
- Edge rendering/CDN for Profile pages at Scale for global first-paint.

## Affected Chapters
2.11 (clarified, not overridden), 4.33, 5.26, 5.30, 13.2, 13.4, 13.25.
