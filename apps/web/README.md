# apps/web — Marketing + Public Profile (R7, ADR-006)

> Part of the Dotstrap monorepo. Implements the FROZEN Architecture Package.
> This folder is an engineering skeleton — no business logic yet.

Next.js app. Server-renders the public Profile page (`/[username]`) for SEO,
first-paint, and accessibility (Lighthouse >=95, WCAG AA — Appendix I). Consumes
the same API contracts + design tokens as the Flutter app. Components are NOT
shared with Flutter (H2).

---
_Do not modify architecture here. Source of truth: `docs/architecture/`._
