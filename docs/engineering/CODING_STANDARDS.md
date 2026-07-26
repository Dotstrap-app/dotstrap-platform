# Coding Standards, Source Control & Developer Experience

## Metadata
| Field | Value |
|---|---|
| Purpose | Keep code consistent, reviewable, and low-friction to contribute to |
| Owner | PLT |
| Applies To | All TypeScript (`services/`, `packages/`, `apps/web`), Dart (`apps/app`) |
| When To Read | Before writing any code; before opening a PR |
| When To Update | When a lint rule, review policy, or branch/commit convention changes |
| Related ADRs | ADR-003 (module boundaries) |
| Related Standards | TESTING_CI_CD.md (CI enforcement of these rules) |
| Review Frequency | Quarterly, or when a recurring PR-review comment suggests a missing rule |

## Purpose
Reduce review friction and defect rate by making style, structure, and process
decisions once, in writing, instead of per pull request.

## Coding Conventions
- TypeScript strict mode everywhere (`tsconfig.base.json`); no `any` without a
  `// TODO(owner): narrow type` comment.
- ESLint + Prettier are the source of truth for style — never hand-debate
  formatting in review; fix the config if the rule is wrong.
- Naming: packages `@dotstrap/<kebab-name>`; modules kebab-case; TS types
  PascalCase; functions/vars camelCase.
- Each core module keeps its six layers (`domain application infrastructure
  interfaces tests documentation`); other modules import **only** the
  `interfaces/` layer (ADR-003).
- No datastore SDK outside `packages/platform-substrate/src/repository`; no AI
  SDK outside `services/ai-gateway/src/providers` (frozen, see
  `docs/project/MEMORY.md`).
- Dart/Flutter: follow `effective_dart` lints; widgets small and composable;
  business logic outside widget classes (testability).

## Source Control
- `main` is always deployable. Work happens on short-lived `feat/…`, `fix/…`,
  `chore/…` branches.
- Every PR requires at least one review from the relevant `CODEOWNERS` owner
  before merge (branch protection enabled from the first commit — this is
  Top-20-gap-adjacent and cheap to configure early).
- Conventional Commits, enforced by `commitlint.config.cjs`:
  `feat(workitem): add create-work-item use case`.
- Squash-merge preferred to keep `main` history linear and bisectable.
- No direct pushes to `main`; no force-push to shared branches.

## Developer Experience
- One-command local setup is the target: `pnpm install && pnpm dev` (web/core)
  and `flutter pub get && flutter run` (app) — document any deviation in the
  root `README.md`, not here.
- Pin all `devDependencies` (closes `docs/project/ISSUE_TRACKER.md` ISS-002)
  so a fresh clone reproduces the same toolchain.
- Pre-commit hooks: lint-staged (ESLint+Prettier) and a secrets scan (see
  SECURITY.md) — fast, local, before CI ever runs.
- Prefer **generator scripts** over bulk hand-authored files for any
  repeatable scaffolding (the pattern used by `scaffold.sh`,
  `scaffold-project-docs.sh`, and this package itself).

## Example: PR Checklist (paste into PR template)
```
- [ ] Lint + typecheck pass locally
- [ ] Tests added/updated (see TESTING_CI_CD.md)
- [ ] No datastore/AI SDK used outside its owning layer
- [ ] Relevant engineering standard(s) consulted: ____________
- [ ] Documentation Impact Analysis run (docs/project/GOVERNANCE.md)
```

## Risks if Ignored
Style churn wastes review time; unpinned dependencies cause "works on my
machine"; unreviewed merges to `main` bypass every other standard in this
package.
