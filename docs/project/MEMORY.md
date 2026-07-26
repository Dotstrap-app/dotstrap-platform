# Project Memory

## Purpose
The **distilled, always-current** set of must-know conventions, constraints,
and standards. It is the graduated output of decisions and lessons: only rules
that are permanent and in force live here. Read this before writing any code.

## What belongs ONLY here
Current rules/conventions/constraints that are in force NOW.

## What must NEVER be here
Narrative of how a rule came to be → DECISIONS / LESSONS_LEARNED (link to them).
Session history → HISTORY. This file stores the *rule*, not the *story*.

## When to Update
Mutable. When a DECISION or LESSON becomes a durable rule, **promote** it here
(a one-line rule + a link). When a rule is retired, remove or mark it and record
the reversal in DECISIONS.

## Relationship (knowledge maturity pipeline)
DECISIONS/LESSONS_LEARNED (narrative, append) → MEMORY (rule, current). MEMORY
is the "graduated" layer; the story stays in the append logs.

---

## Project Overview
Dotstrap is an **AI-native Business Front Desk**: a public conversational front
door (anonymous + authenticated) backed by a modular-monolith core that turns
conversations into structured Work Items. Full picture: `Dotstrap.md`,
`docs/architecture/README.md`.

## Architecture Rules (FROZEN)
- Exactly **three deployables**: `core`, `ai-gateway`, `conversation-engine` (D-001, ADR-003).
- Exactly **14 bounded modules** in `core` — never merged/split (Appendix B/C).
- AI provider access **only** via `ai-gateway`, residency-first (D-003, ADR-004).
- Anonymous surface abuse controls are **launch-blocking** (ADR-005).
- Web + App share **tokens only**, never components (ADR-006).
- Events via **transactional outbox** + versioned schema (ADR-007).
- If code and architecture disagree, **architecture wins**.

## Repository Conventions
- pnpm workspaces monorepo: `apps/ services/ packages/ contracts/
  design-tokens/ infra/ config/ scripts/ docs/ .github/`.
- Each core module has six layers: `domain application infrastructure
  interfaces tests documentation`. Others import only a module's `interfaces/`.

## Naming Conventions
- Packages: `@dotstrap/<kebab-name>`. Modules: kebab-case (`workitem`,
  `search-indexer`). TS: PascalCase types, camelCase funcs. Regions: `eu us in`.

## Coding Standards
- TypeScript strict everywhere (`tsconfig.base.json`).
- No datastore SDK outside `packages/platform-substrate/src/repository` (D-002).
- No AI SDK outside `services/ai-gateway/src/providers` (D-003).
- Every event validates against `contracts/events/registry/` (ADR-007).

## Branch & Commit Style
- `main` always deployable; short-lived `feat/…|fix/…` branches; PRs per
  `.github/CODEOWNERS`.
- Conventional Commits enforced by `commitlint.config.cjs`. Example:
  `feat(workitem): add create-work-item use case`.

## Technology Stack
- Backend: TypeScript + Node 20, Cloud Run. Web: Next.js. App: Flutter/Dart.
- Data: Firestore (regional), Pub/Sub, BigQuery. Infra: Terraform, Firebase.
- **No new technologies without an ADR** (Constitution Ch.4).

## Things Never To Do
- Never read another module's Firestore collection directly.
- Never call an AI SDK outside `ai-gateway`.
- Never silently edit an accepted ADR or an append-only doc — supersede it.
- Never merge/split the 14 modules without a new ADR.
- Never commit `.env`, service-account JSON, or any secret.
- Never bypass the tenant-scoped repository "for convenience."

## Reusable Knowledge
- `emit_pair()` in `scripts/` keeps `.sh`/`.ps1` twins in sync from one source.
- The idempotent `write_file()`/`--dry-run`/`--force`+confirm pattern is the
  standard for any future generator.

## AI Instructions
1. Treat `docs/architecture/` + `docs/execution/` as frozen/read-only.
2. Prefer **generator scripts** over bulk direct file creation (LL-002).
3. Obey GOVERNANCE; run the DIA checklist every session.
4. Never invent a 4th deployable/15th module/new tech without flagging an ADR.
5. Before implementing, read the relevant `docs/engineering/` standards for
   the area touched (see DEVELOPMENT_PLAYBOOK "Relevant Engineering
   Standards") — don't guess at security/testing/observability conventions.
6. End every session: append HISTORY and append a new AI_HANDOFF block.

## Known Assumptions
- MVP launches single-region first (`eu` default in `.env.example`); multi-
  region follows staged GA (Exec §19).
- Firestore + Pub/Sub + Firebase Auth are the assumed primitives until an ADR
  changes them.
