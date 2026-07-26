#!/usr/bin/env bash
# =============================================================================
#  Dotstrap — Engineering Standards Package Generator
#  File:    scaffold-engineering-docs.sh
#  Purpose: Idempotently generate docs/engineering/ — the concrete, checklist-
#           grade TECHNICAL STANDARDS package that defines how every
#           implementation must be built at Dotstrap.
#
#  This is NOT EKOS (docs/project/). EKOS governs process and knowledge flow
#  (how work and knowledge move). This package governs engineering quality
#  (how software must be built): security, APIs, testing enforcement,
#  observability, client behavior, AI safety, cost control, and delivery.
#
#  ORIGIN: Produced from a two-phase Engineering Readiness Review —
#    Phase A: "Given our frozen EKOS, what engineering standards are still
#              missing before we begin implementation?"
#    Phase B: "If any are missing, where should they live?"
#  Outcome: a single new sibling folder, docs/engineering/, added WITHOUT
#  restructuring EKOS (see docs/project/DECISIONS.md D-006).
#
#  GENERATES (12 documents — 11 standards + 1 index, deliberately CONSOLIDATED
#  rather than one-file-per-narrow-topic, to stay maintainable at startup scale):
#    README.md                    index, task->standard lookup, event matrix
#    CODING_STANDARDS.md          coding conventions, source control, DX
#    SECURITY.md                  authn, authz, encryption, secrets, secure
#                                  coding, threat modeling
#    PRIVACY_COMPLIANCE.md        privacy engineering + regulatory compliance
#    API_DATA_STANDARDS.md        API engineering + data engineering
#    CLIENT_STANDARDS.md          networking, offline-first, sync, caching,
#                                  accessibility, i18n
#    OBSERVABILITY_MONITORING.md  logging, tracing, metrics, alerting
#    RELIABILITY_SRE.md           reliability engineering, SLOs, SRE readiness
#    TESTING_CI_CD.md             testing strategy enforcement, CI/CD, DevOps
#    PERFORMANCE_SCALABILITY.md   performance budgets, scalability posture
#    AI_ENGINEERING.md            AI-specific safety/eval/cost standards
#    FINOPS_OPERATIONS.md         cost engineering (FinOps), analytics
#                                  conventions, operational-readiness checklist
#
#  LIFECYCLE: every document here is MUTABLE (edited in place as standards
#  evolve — never append-only; these are current rules, not a history log).
#  Each carries the same metadata discipline as EKOS: Purpose, Owner, Applies
#  To, When To Read, When To Update, Related ADRs, Related Standards, Review
#  Frequency — so any AI or engineer knows when to read it, why it exists, and
#  when to change it, without guessing.
#
#  RULES HONORED (same safety contract as scaffold.sh / scaffold-project-docs.sh):
#    * Idempotent      — safe to re-run; existing files are skipped.
#    * Never overwrites — without --force (and --force still prompts unless --yes).
#    * Dry-run support  — preview with no writes.
#    * Every file is immediately usable: real content + real examples.
#
#  USAGE:
#    ./scaffold-engineering-docs.sh [--force] [--yes] [--dry-run] [--help]
# =============================================================================

set -euo pipefail

readonly SCRIPT_VERSION="1.0.0"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly ROOT_DIR
readonly DOCS_DIR="$ROOT_DIR/docs/engineering"

FORCE=0
ASSUME_YES=0
DRY_RUN=0
FILES_CREATED=0
FILES_SKIPPED=0
FILES_OVERWRITTEN=0
DIRS_CREATED=0

usage() {
  sed -n '2,45p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
  exit 0
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --force)   FORCE=1 ;;
    --yes|-y)  ASSUME_YES=1 ;;
    --dry-run) DRY_RUN=1 ;;
    --help|-h) usage ;;
    *) echo "Unknown flag: $1 (use --help)"; exit 2 ;;
  esac
  shift
done

if [[ -t 1 ]]; then
  C_RESET="\033[0m"; C_DIM="\033[2m"; C_GREEN="\033[32m"; C_YELLOW="\033[33m"
  C_BLUE="\033[34m"; C_RED="\033[31m"; C_BOLD="\033[1m"
else
  C_RESET=""; C_DIM=""; C_GREEN=""; C_YELLOW=""; C_BLUE=""; C_RED=""; C_BOLD=""
fi

log()  { printf "%b\n" "${C_DIM}-${C_RESET} $*"; }
info() { printf "%b\n" "${C_BLUE}i${C_RESET} $*"; }
ok()   { printf "%b\n" "${C_GREEN}v${C_RESET} $*"; }
warn() { printf "%b\n" "${C_YELLOW}!${C_RESET} $*"; }
err()  { printf "%b\n" "${C_RED}x${C_RESET} $*" >&2; }
hdr()  { printf "\n%b\n" "${C_BOLD}${C_BLUE}== $* ==${C_RESET}"; }

ensure_dir() {
  local d="$1"
  if [[ -d "$d" ]]; then return 0; fi
  if [[ $DRY_RUN -eq 1 ]]; then log "[dry-run] mkdir -p $d"; return 0; fi
  mkdir -p "$d"
  DIRS_CREATED=$((DIRS_CREATED + 1))
}

confirm_overwrite() {
  local path="$1"
  [[ $ASSUME_YES -eq 1 ]] && return 0
  printf "%b" "${C_YELLOW}?${C_RESET} '$path' exists. Overwrite? [y/N] "
  read -r reply </dev/tty || reply="n"
  [[ "$reply" =~ ^[Yy]$ ]]
}

# write_file <path>  (content read from stdin heredoc)
write_file() {
  local path="$1"
  local dir; dir="$(dirname "$path")"
  ensure_dir "$dir"

  if [[ -f "$path" ]]; then
    if [[ $FORCE -eq 1 ]] && confirm_overwrite "$path"; then
      if [[ $DRY_RUN -eq 1 ]]; then log "[dry-run] overwrite $path"; cat >/dev/null; return 0; fi
      cat > "$path"
      FILES_OVERWRITTEN=$((FILES_OVERWRITTEN + 1))
      warn "overwrote $path"
    else
      cat >/dev/null
      FILES_SKIPPED=$((FILES_SKIPPED + 1))
      log "skip (exists) $path"
    fi
    return 0
  fi

  if [[ $DRY_RUN -eq 1 ]]; then log "[dry-run] create $path"; cat >/dev/null; return 0; fi
  cat > "$path"
  FILES_CREATED=$((FILES_CREATED + 1))
  ok "created $path"
}

# ============================================================================
#  1. README.md — index + task->standard lookup + event matrix
# ============================================================================
gen_readme() {
  write_file "$DOCS_DIR/README.md" <<'EOF'
# Dotstrap Engineering Standards — The Technical Quality Bar

## Purpose
`docs/engineering/` defines **how software must be built** at Dotstrap:
concrete, checklist-grade standards for security, APIs, data, client behavior,
testing enforcement, observability, reliability, performance, AI safety, and
cost control. It is the technical companion to `docs/architecture/` (what we
build) and `docs/execution/` (how we sequence the build).

## Relationship to EKOS (docs/project/)
EKOS governs **process and knowledge flow** — how sessions hand off, how
decisions are recorded, how documentation stays honest. This package governs
**engineering quality** — the bar every implementation must clear. They are
deliberately separate (Law 1, Single Source of Truth, in
`docs/project/GOVERNANCE.md`): mixing "how we work" with "how we build" would
give one folder two unrelated responsibilities.

```
docs/architecture/   -> What are we building?          (frozen)
docs/execution/       -> How will we build it, in order? (frozen)
docs/engineering/      -> How must every implementation be built? (mutable, THIS)
docs/project/           -> Current project state + engineering workflow (EKOS)
docs/templates/          -> Reusable checklist/document templates
```

## Why 11 documents, not 20+
An initial review proposed one narrow document per topic (authn, authz,
encryption, secrets, secure-coding, threat-model, ... ~20+ files). That was
judged too heavy to maintain at startup scale. Related topics are
**consolidated** into one comprehensive document instead — same coverage,
far less maintenance overhead. See `docs/project/DECISIONS.md` D-006.

## Lifecycle
Every document here is **Mutable** — edited in place as standards evolve.
None are append-only; these are current rules, not a history log (the
*history* of why a standard changed belongs in `docs/project/DECISIONS.md` or
`LESSONS_LEARNED.md`, cross-referenced from here).

## Metadata Discipline (every standard follows this header)
So any AI or engineer knows when to read it, why it exists, and when to change
it — without guessing:

| Field | Meaning |
|---|---|
| Purpose | Why this standard exists |
| Owner | Who is accountable for keeping it current |
| Applies To | Which deployables/modules/surfaces it governs |
| When To Read | The trigger for consulting it before implementation |
| When To Update | The trigger for editing it |
| Related ADRs | Which frozen architecture decisions it operationalizes |
| Related Standards | Which other engineering docs it overlaps/depends on |
| Review Frequency | How often it must be revisited even with no trigger |

## Document Directory

| Document | Consolidates | Owner |
|---|---|---|
| CODING_STANDARDS.md | Coding standards, source control, developer experience | PLT |
| SECURITY.md | Security engineering, authn, authz, encryption, secrets, secure coding, threat modeling | SEC |
| PRIVACY_COMPLIANCE.md | Privacy engineering, regulatory compliance | SEC |
| API_DATA_STANDARDS.md | API engineering, data engineering | CORE |
| CLIENT_STANDARDS.md | Networking, offline-first, synchronization, caching, accessibility, i18n | WEB+APP |
| OBSERVABILITY_MONITORING.md | Observability, monitoring | PLT |
| RELIABILITY_SRE.md | Reliability engineering, SRE readiness, SLOs | PLT |
| TESTING_CI_CD.md | Testing strategy enforcement, CI/CD, DevOps | PLT |
| PERFORMANCE_SCALABILITY.md | Performance engineering, scalability | PLT |
| AI_ENGINEERING.md | AI-specific engineering standards | AIE |
| FINOPS_OPERATIONS.md | Cost engineering (FinOps), analytics conventions, operational readiness | PLT |

## Task -> Standard Lookup (read only what's relevant — see
DEVELOPMENT_PLAYBOOK "Relevant Engineering Standards")

| If you are implementing... | Read |
|---|---|
| Login, sessions, tokens | SECURITY.md |
| Role/permission checks, tenant access | SECURITY.md |
| Anything touching user data fields | PRIVACY_COMPLIANCE.md |
| A new/changed API endpoint or event | API_DATA_STANDARDS.md |
| A Firestore schema or migration | API_DATA_STANDARDS.md |
| Offline behavior in `apps/app` | CLIENT_STANDARDS.md |
| A cache layer (CDN, in-memory, client) | CLIENT_STANDARDS.md |
| UI components (web or app) | CLIENT_STANDARDS.md (accessibility + i18n) |
| Logging/tracing in any service | OBSERVABILITY_MONITORING.md |
| A new alert or dashboard | OBSERVABILITY_MONITORING.md |
| A new deployable or SLO | RELIABILITY_SRE.md |
| An incident runbook | RELIABILITY_SRE.md |
| Any new test | TESTING_CI_CD.md |
| A CI/CD pipeline change | TESTING_CI_CD.md |
| Anything performance-sensitive | PERFORMANCE_SCALABILITY.md |
| Anything in `ai-gateway` / `conversation-engine` | AI_ENGINEERING.md |
| Anything with a cost/budget implication | FINOPS_OPERATIONS.md |
| A go-live / launch checklist | FINOPS_OPERATIONS.md |

## Event -> Standard Matrix (impact analysis for this package)
Mirrors `docs/project/DOCUMENTATION_MATRIX.md`'s "ENG" column — this is the
detail behind it. Legend: x = update required, blank = not required.

| Event | COD | SEC | PRIV | API | CLI | OBS | REL | TEST | PERF | AI | FIN |
|---|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|
| New auth/session mechanism | | x | | | | | | | | | |
| New role/permission | | x | | | | | | | | | |
| New user-data field stored | | | x | x | | | | | | | |
| New/changed API or event schema | | | | x | | | | | | | |
| New client cache/offline behavior | | | | | x | | | | | | |
| New UI surface (web/app) | | | | | x | | | | | | |
| New log/metric/trace added | | | | | | x | | | | | |
| New alert/dashboard | | | | | | x | | | | | |
| New deployable or SLO target | | | | | | | x | | | | |
| New CI gate or test category | | | | | x* | | | x | | | |
| Performance budget changed | | | | | | | | | x | | |
| AI provider/prompt/eval change | | | | | | | | | | x | |
| Cost/budget guardrail changed | | | | | | | | | | | x |
| Public launch readiness review | x | x | x | x | x | x | x | x | x | x | x |

`x*` = client testing (e2e/a11y) crosses into CLIENT_STANDARDS.md.
Column key: COD=CODING_STANDARDS, SEC=SECURITY, PRIV=PRIVACY_COMPLIANCE,
API=API_DATA_STANDARDS, CLI=CLIENT_STANDARDS, OBS=OBSERVABILITY_MONITORING,
REL=RELIABILITY_SRE, TEST=TESTING_CI_CD, PERF=PERFORMANCE_SCALABILITY,
AI=AI_ENGINEERING, FIN=FINOPS_OPERATIONS.

## Review Cadence
| Cadence | Documents |
|---|---|
| Every milestone (M0, M1, ...) | SECURITY, RELIABILITY_SRE, TESTING_CI_CD |
| Every phase (docs/execution/phases.md) | API_DATA_STANDARDS, CLIENT_STANDARDS, AI_ENGINEERING |
| Quarterly or on trigger | CODING_STANDARDS, OBSERVABILITY_MONITORING, PERFORMANCE_SCALABILITY, FINOPS_OPERATIONS |
| Before each regional launch | PRIVACY_COMPLIANCE |

## Origin
Produced from a two-phase Engineering Readiness Review (see
`docs/project/HISTORY.md` Session 7, `docs/project/DECISIONS.md` D-006).
Phase A assessed engineering maturity across 36 categories; Phase B decided
placement without touching EKOS structurally.

## Last Updated
2026-07-26 — initial generation (v1.0.0), 11 standards + this index.
EOF
}

# ============================================================================
#  2. CODING_STANDARDS.md
# ============================================================================
gen_coding_standards() {
  write_file "$DOCS_DIR/CODING_STANDARDS.md" <<'EOF'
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
EOF
}

# ============================================================================
#  3. SECURITY.md
# ============================================================================
gen_security() {
  write_file "$DOCS_DIR/SECURITY.md" <<'EOF'
# Security Engineering

## Metadata
| Field | Value |
|---|---|
| Purpose | Prevent unauthorized access, data leakage, and abuse across every surface |
| Owner | SEC |
| Applies To | All three deployables (`core`, `ai-gateway`, `conversation-engine`), `apps/web`, `apps/app` |
| When To Read | Before implementing auth, permissions, secrets handling, or any public-facing surface |
| When To Update | After a threat-model review, a security incident, or a new auth/RBAC mechanism |
| Related ADRs | ADR-004 (AI residency), ADR-005 (anonymous surface abuse controls), ADR-006 (token sharing), Principle 6/7 (repository-only persistence) |
| Related Standards | PRIVACY_COMPLIANCE.md, API_DATA_STANDARDS.md, AI_ENGINEERING.md |
| Review Frequency | Every milestone (M0–M7), and immediately after any incident |

Consolidates: Security Engineering, Authentication, Authorization, Encryption,
Secrets Management, Secure Coding, Threat Modeling.

## Authentication
- Firebase Auth is the identity provider (frozen assumption, `MEMORY.md`).
- Short-lived ID tokens; refresh via Firebase SDK, never hand-rolled.
- Web and App share **tokens only**, never UI components or session state
  (ADR-006, H2) — each surface manages its own token storage per platform
  best practice (httpOnly/secure cookies for web, secure keystore for app).
- Anonymous sessions (public conversation surface) get a distinct, rate-
  limited, non-privileged token class — never silently upgraded to an
  authenticated session without an explicit sign-in step.

## Authorization
- All access control enforced at the tenant-scoped repository layer in
  `packages/platform-substrate` (Principle 6/7) — never re-implemented ad hoc
  in a module.
- Role model: minimum viable set (`owner`, `admin`, `member`, `viewer`) scoped
  per `{regionId, workspaceId}`; extend only via an ADR-worthy discussion if a
  new role class is needed (not a per-feature flag).
- Every repository call **must** carry tenant context; a call without it is a
  bug, not a feature — add to the tenant-isolation regression suite (see
  TESTING_CI_CD.md).

## Encryption
- In transit: TLS everywhere (Cloud Run default; enforce HSTS on `apps/web`).
- At rest: Firestore/Cloud Storage default encryption; no plaintext secrets or
  PII in logs (see OBSERVABILITY_MONITORING.md "Log Hygiene").
- Key management: Google Cloud KMS for any application-level encryption need
  (e.g. field-level encryption for sensitive Profile data) — do not hand-roll
  crypto.

## Secrets Management
- All secrets (AI provider keys, service-account credentials, webhook
  signing secrets) live in Secret Manager, never in `.env` files committed to
  git, never in client bundles.
- Pre-commit + CI secrets scanning (gitleaks or equivalent) wired from the
  **first commit** of Phase 0 — this is cheap now, expensive after a leak.
- Rotate AI provider keys on a fixed schedule and immediately on suspected
  exposure; document the rotation runbook in `docs/engineering/` when first
  needed (extend this file, don't create a new one).

## Secure Coding
- Validate all external input at the boundary (API handlers, event
  consumers) — never trust client-supplied `workspaceId`/`regionId`; derive
  tenant context from the verified token, not request parameters.
- Output-encode anything rendered in `apps/web` (Next.js escapes by default —
  never bypass with raw HTML injection without a documented, reviewed reason).
- No string-concatenated queries anywhere (Firestore SDK is parameterized by
  design — keep it that way).
- Dependency scanning (`npm audit` / Dependabot equivalent) in CI before GA;
  acceptable to defer to MVP per the Engineering Readiness Review, but must
  not be skipped at GA.

## Threat Modeling
- STRIDE-based threat model required for `conversation-engine` (public,
  anonymous-accessible) **before** any public deploy — this is launch-blocking
  per ADR-005 and tracked as `docs/project/RISK_REGISTER.md` R-003.
- Any surface that accepts anonymous/unauthenticated traffic requires a
  threat model before it goes live; authenticated-only surfaces get one
  before GA.

## Example: Minimum Security Bar for a New Module
```
1. Repository access only via platform-substrate (no direct Firestore SDK).
2. Every write path derives tenant context from the verified token.
3. No secret, key, or credential appears in code, logs, or client bundle.
4. Input validated at every public entry point (API handler / event consumer).
5. If publicly reachable: threat model completed before deploy.
```

## Risks if Ignored
Cross-tenant data leakage (RISK_REGISTER R-002), public abuse of anonymous
surfaces (R-003), leaked AI provider credentials leading to unbounded cost or
provider account suspension.
EOF
}

# ============================================================================
#  4. PRIVACY_COMPLIANCE.md
# ============================================================================
gen_privacy_compliance() {
  write_file "$DOCS_DIR/PRIVACY_COMPLIANCE.md" <<'EOF'
# Privacy Engineering & Regulatory Compliance

## Metadata
| Field | Value |
|---|---|
| Purpose | Prevent PII sprawl and keep the platform compliant as it enters regulated regions |
| Owner | SEC |
| Applies To | `identity`, `organization`, `profile`, `conversation` modules; any module storing user data |
| When To Read | Before adding a new user-data field, before a regional launch |
| When To Update | When a new data category is introduced, or before entering a new regulatory region |
| Related ADRs | ADR-004 (residency-first AI routing) |
| Related Standards | SECURITY.md (encryption/access control), API_DATA_STANDARDS.md (schema) |
| Review Frequency | Before every regional launch; otherwise annually |

## Privacy Engineering
- **Data minimization by default**: only collect a field if a shipped feature
  reads or writes it. No speculative "might need it later" fields.
- **Data classification** — every stored field must be tagged as one of:

| Class | Examples | Handling |
|---|---|---|
| Public | Display name, public profile bio | No special handling |
| Internal | Workspace settings, task metadata | Standard access control (SECURITY.md) |
| Sensitive | Email, phone, billing details | Access-logged, encrypted at rest, minimal retention |
| Prohibited (until reviewed) | Government ID, health data, precise geolocation | Do not collect without a compliance + architecture review |

- Conversation transcripts (anonymous or authenticated) are **Sensitive by
  default** until a data-retention policy is explicitly set per region.

## Regulatory Compliance
- Dotstrap's residency-first architecture (ADR-004) is the primary compliance
  lever: data stays in its region (`eu`, `us`, `in`) by design, not by
  after-the-fact filtering.
- **Do not build a full GDPR operational runbook before it's needed.** If the
  first public launch is not EU-focused, defer the formal data-subject-request
  runbook until an EU rollout is actually planned (per Engineering Readiness
  Review refinement). The requirement that matters *now* is narrower:
  **avoid collecting or storing data in a way that would make later
  compliance difficult** — i.e., honor the data classification table above
  from day one, even before a formal runbook exists.
- When an EU (or other regulated-region) launch is scheduled, add here:
  a data-subject access/erasure request runbook, a data-processing-agreement
  checklist for any new AI provider, and a consent/cookie-notice standard for
  `apps/web`.

## Example: Pre-Launch Privacy Checklist (expand into a full runbook only when a regulated-region launch is scheduled)
```
- [ ] Every stored field classified per the table above
- [ ] No Prohibited-class data collected without a documented review
- [ ] Conversation transcript retention period explicitly set per region
- [ ] AI provider DPA confirmed for the region it serves (ties to ADR-004)
```

## Risks if Ignored
Retrofitting data classification after Profile/Conversation modules ship is
expensive (requires backfills and consent re-collection); launching in a
regulated region without a runbook risks legal exposure and delayed launch.
EOF
}

# ============================================================================
#  5. API_DATA_STANDARDS.md
# ============================================================================
gen_api_data_standards() {
  write_file "$DOCS_DIR/API_DATA_STANDARDS.md" <<'EOF'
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
EOF
}

# ============================================================================
#  6. CLIENT_STANDARDS.md
# ============================================================================
gen_client_standards() {
  write_file "$DOCS_DIR/CLIENT_STANDARDS.md" <<'EOF'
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
EOF
}

# ============================================================================
#  7. OBSERVABILITY_MONITORING.md
# ============================================================================
gen_observability_monitoring() {
  write_file "$DOCS_DIR/OBSERVABILITY_MONITORING.md" <<'EOF'
# Observability & Monitoring

## Metadata
| Field | Value |
|---|---|
| Purpose | Make system behavior debuggable and deviations visible, from day one |
| Owner | PLT |
| Applies To | All three deployables |
| When To Read | Before writing the first line of `platform-substrate` or any service code |
| When To Update | When a new signal type, alert, or dashboard convention is introduced |
| Related ADRs | ADR-007 (event flow needs to be traceable end-to-end) |
| Related Standards | RELIABILITY_SRE.md (what the signals feed into) |
| Review Frequency | Every milestone |

Consolidates: Observability, Monitoring.

**Why this is P0, not deferred:** structured logging and trace IDs are cheap
to add when a service is first written and expensive to retrofit once dozens
of call sites exist without them. This is one of the four items the
Engineering Readiness Review flagged as "do concurrently with Phase 0, not
after."

## Structured Logging
- Every log line is structured JSON: `{ timestamp, severity, service, module,
  traceId, tenantId?, message, ...context }` — never a bare string.
- **Never log secrets, tokens, or raw PII** (ties to SECURITY.md/
  PRIVACY_COMPLIANCE.md) — log the field's classification-safe representation
  (e.g. `userId`, not `email`).
- Log levels: `error` (needs attention now), `warn` (degraded but functioning),
  `info` (notable state change), `debug` (local dev only, stripped in prod
  builds).

## Tracing
- Every request/event carries a `traceId` generated at ingress (API gateway or
  event consumer) and propagated through every downstream call, including
  across the outbox (ADR-007) — this is what makes a cross-service bug
  debuggable at all.
- `ai-gateway` calls include the `traceId` in provider-call metadata (where
  the provider API allows) to correlate cost/latency back to the originating
  request.

## Metrics
- Minimum per-deployable metric set from first deploy: request rate, error
  rate, p50/p95/p99 latency, and (for `ai-gateway`) cost per request and
  provider-call latency.
- Business metrics (Work Items created, conversations started) are a
  `docs/engineering/FINOPS_OPERATIONS.md`/analytics concern, not this file's.

## Alerting
- Alert on symptom, not cause: "error rate > X% for 5 minutes", not
  "CPU > 80%" (cause-based alerts belong in a dashboard, not a page).
- Every alert has a linked runbook (even a one-line "check RISK_REGISTER
  R-003" is acceptable pre-GA) — an alert with no next action is noise.

## Example: Minimum Observability Bar for a New Service
```
1. Structured JSON logs with traceId on every line.
2. traceId propagated from ingress through every downstream call.
3. Request rate / error rate / latency metrics exported.
4. No secret or raw PII ever logged.
```

## Risks if Ignored
Undebuggable production issues once multiple services are involved; retrofitting
tracing after the fact requires touching every call site instead of one
middleware layer.
EOF
}

# ============================================================================
#  8. RELIABILITY_SRE.md
# ============================================================================
gen_reliability_sre() {
  write_file "$DOCS_DIR/RELIABILITY_SRE.md" <<'EOF'
# Reliability Engineering & SRE Readiness

## Metadata
| Field | Value |
|---|---|
| Purpose | Define predictable failure behavior and how the team operates what it builds |
| Owner | PLT |
| Applies To | `core`, `ai-gateway`, `conversation-engine` |
| When To Read | Before a deployable takes real (non-emulator) traffic |
| When To Update | After an incident, or when an SLO target changes |
| Related ADRs | ADR-005 (abuse-control degradation ladder), ADR-007 (outbox reliability) |
| Related Standards | OBSERVABILITY_MONITORING.md (the signals SLOs are measured from) |
| Review Frequency | Before each milestone that adds public traffic |

Consolidates: Reliability Engineering, SRE Readiness, SLOs.

## Reliability Engineering
- Every deployable degrades gracefully under partial failure: `ai-gateway`
  unavailable => `core` surfaces a clear "AI temporarily unavailable" state,
  never a generic 500; `conversation-engine` under abuse load => circuit
  breaker + degradation ladder (ADR-005), never an unbounded queue.
- No single point of failure introduced without an explicit note in
  `docs/project/RISK_REGISTER.md`.

## SLOs (Service Level Objectives)
Set targets before public traffic, refine with real data after:

| Deployable | Availability target | p95 latency target |
|---|---|---|
| core | 99.5% (MVP) -> 99.9% (GA) | 500ms |
| ai-gateway | 99% (MVP) -> 99.5% (GA) | 3s (provider-dependent) |
| conversation-engine | 99% (MVP) -> 99.9% (GA) | 2s |

- SLOs are **targets to design against**, not commitments to publish
  externally until GA — internal use is enough at MVP/Beta.

## SRE Readiness
- Minimum on-call posture before public beta: one identified responder, a
  paging path for `error rate` alerts (OBSERVABILITY_MONITORING.md), and a
  runbook skeleton per deployable (even a one-page "check X, restart Y" is
  sufficient pre-GA).
- Incident postmortems are blameless and feed
  `docs/project/LESSONS_LEARNED.md` (an LL- entry) plus, if a durable fix
  emerges, a promotion into `docs/project/MEMORY.md` — this connects directly
  to EKOS's knowledge lifecycle.

## Example: Runbook Skeleton
```
# Runbook: <deployable> <symptom>
1. Confirm via dashboard: <link/metric>
2. Likely cause(s): <list>
3. Immediate mitigation: <steps>
4. Escalation: <who/when>
5. Postmortem: file an LL- entry within 48h
```

## Risks if Ignored
No clear signal for "is it actually broken"; incidents repeat because lessons
aren't captured; abuse traffic degrades the whole platform instead of just the
public surface (RISK_REGISTER R-003).
EOF
}

# ============================================================================
#  9. TESTING_CI_CD.md
# ============================================================================
gen_testing_ci_cd() {
  write_file "$DOCS_DIR/TESTING_CI_CD.md" <<'EOF'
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
EOF
}

# ============================================================================
#  10. PERFORMANCE_SCALABILITY.md
# ============================================================================
gen_performance_scalability() {
  write_file "$DOCS_DIR/PERFORMANCE_SCALABILITY.md" <<'EOF'
# Performance Engineering & Scalability

## Metadata
| Field | Value |
|---|---|
| Purpose | Set measurable performance targets and avoid premature-scale over-engineering |
| Owner | PLT |
| Applies To | `core`, `ai-gateway`, `conversation-engine`, `apps/web` |
| When To Read | Before optimizing anything, or before a load test |
| When To Update | When a budget is missed, or a scale assumption changes |
| Related ADRs | none directly |
| Related Standards | RELIABILITY_SRE.md (SLOs), CLIENT_STANDARDS.md (caching) |
| Review Frequency | Before Beta, and before any milestone with expected traffic growth |

Consolidates: Performance Engineering, Scalability.

## Performance Budgets
| Surface | Budget |
|---|---|
| `apps/web` Largest Contentful Paint | < 2.5s (p75) |
| `core` API p95 latency | 500ms (see RELIABILITY_SRE.md SLOs) |
| `ai-gateway` provider round-trip | provider-dependent; track separately per provider |
| `conversation-engine` first-token latency | < 2s for streaming responses |

- Set budgets **now** (even without measurement) so there is something to
  regress against; measure and refine once real traffic exists.

## Scalability Posture
- Cloud Run autoscaling handles horizontal scale for all three deployables by
  default — no custom autoscaling logic needed at MVP/Beta.
- Firestore scales per-collection; the tenant-scoped repository design
  (Principle 6) already avoids the most common hot-partition mistake
  (global unsharded counters) — confirm this holds before GA traffic.
- Defer: read replicas, multi-region active-active, custom load balancers —
  none of these are needed before demonstrated scale pressure. Do not
  pre-build them (this is a deliberately **Redundant-for-current-stage**
  category per the Engineering Readiness Review).

## Load Testing
- Required before any public deploy of `conversation-engine` (anonymous
  surface, abuse-prone — ties to RISK_REGISTER R-003): confirm rate limiting
  and circuit breaker actually trigger under burst load, not just in theory.
- Not required for `core`/`ai-gateway` before MVP; add before GA.

## Example: Performance Regression Check (add once measurable)
```
- [ ] p95 latency within budget on the affected endpoint
- [ ] No new N+1 repository calls introduced
- [ ] Bundle size delta reviewed for apps/web if the change touches client code
```

## Risks if Ignored
No baseline means no way to detect regressions; premature scale
infrastructure wastes engineering time the startup doesn't have yet;
un-load-tested abuse controls fail exactly when they're needed most.
EOF
}

# ============================================================================
#  11. AI_ENGINEERING.md
# ============================================================================
gen_ai_engineering() {
  write_file "$DOCS_DIR/AI_ENGINEERING.md" <<'EOF'
# AI Engineering Standards

## Metadata
| Field | Value |
|---|---|
| Purpose | Safe, evaluable, cost-bounded AI behavior |
| Owner | AIE |
| Applies To | `ai-gateway`, `conversation-engine` |
| When To Read | Before implementing any AI provider integration, prompt, or eval |
| When To Update | When a new provider is added, or a safety incident occurs |
| Related ADRs | ADR-004 (residency-first routing), ADR-005 (anonymous abuse controls) |
| Related Standards | SECURITY.md (secrets, threat model), FINOPS_OPERATIONS.md (cost guardrails) |
| Review Frequency | Every phase that touches `ai-gateway`/`conversation-engine`, and after any provider incident |

This document extends ADR-004/005 with concrete, checklist-grade standards —
it does not replace or restate the ADRs.

## Provider Integration
- Only `services/ai-gateway/src/providers` may call an AI provider SDK
  (frozen, `MEMORY.md`) — this file defines *how* that call must behave.
- Residency filter runs **before** cost/latency routing on every request
  (ADR-004) — a region with zero compliant providers fails closed, never
  falls back to a non-compliant region.
- Provider failover: if the primary provider for a region errors or times
  out, retry once against a documented backup provider for that region if
  one is configured; otherwise fail closed with a clear user-facing message
  (ties to RELIABILITY_SRE.md "graceful degradation").

## Prompt & Injection Safety
- Treat all user input (especially on the anonymous `conversation-engine`
  surface) as untrusted when constructing prompts — never directly
  concatenate raw user input into a system prompt without a delimiter/
  escaping strategy.
- System prompts and instructions are never fully determined by user input;
  maintain a clear separation between system instructions and user content.
- Log prompt/response pairs only in a PII-scrubbed form (ties to
  PRIVACY_COMPLIANCE.md) for eval and abuse-review purposes.

## Evaluation
- Before any prompt/model change ships, run it against a small fixed eval set
  (even 10-20 representative conversation examples is enough at MVP) to catch
  obvious regressions — this does not need to be a large infrastructure
  investment yet.
- Track a basic quality signal (thumbs up/down or equivalent) from the first
  authenticated conversation feature, feeding `FINOPS_OPERATIONS.md`
  analytics conventions.

## Abuse & Cost Controls (anonymous surface)
- Rate limiting, bot-challenge, and circuit breaker are **launch-blocking**
  for `conversation-engine` (ADR-005, RISK_REGISTER R-003) — not optional
  hardening to add later.
- Every AI request has a hard per-request token/cost ceiling; requests
  exceeding it are rejected before reaching the provider, not after.

## Example: Minimum AI-Safety Bar for a New AI Feature
```
1. Provider call only via ai-gateway/src/providers.
2. Residency check passes before any cost/latency routing decision.
3. User input never directly concatenated into a system-level instruction.
4. Per-request cost ceiling enforced before the provider call.
5. If anonymous-accessible: rate limit + circuit breaker verified under load.
```

## Risks if Ignored
Prompt injection leading to unsafe outputs; unbounded cost from a single
abusive session; residency violations creating regulatory exposure in `eu`/
`in`.
EOF
}

# ============================================================================
#  12. FINOPS_OPERATIONS.md
# ============================================================================
gen_finops_operations() {
  write_file "$DOCS_DIR/FINOPS_OPERATIONS.md" <<'EOF'
# Cost Engineering (FinOps), Analytics & Operational Readiness

## Metadata
| Field | Value |
|---|---|
| Purpose | Keep spend predictable and define what "ready to launch" concretely means |
| Owner | PLT |
| Applies To | All deployables (cost), `apps/web`/`apps/app` (analytics) |
| When To Read | Before enabling public/anonymous traffic; before a launch |
| When To Update | When a budget threshold, alert, or launch-checklist item changes |
| Related ADRs | ADR-005 (abuse => cost risk) |
| Related Standards | AI_ENGINEERING.md (per-request cost ceiling), RELIABILITY_SRE.md |
| Review Frequency | Before every public launch; monthly once live |

Consolidates: Cost Engineering (FinOps), Analytics conventions, Operational
Readiness.

## Cost Engineering (FinOps)
- Budget alerts configured **per deployable and per AI provider** before any
  anonymous traffic is enabled — this directly mitigates the abuse-driven
  cost risk in `docs/project/RISK_REGISTER.md` R-003.
- Cost attribution: every AI-gateway request tagged with `traceId` (see
  OBSERVABILITY_MONITORING.md) so spend can be traced back to a feature or
  abuse pattern, not just a monthly total.
- Set a hard monthly ceiling per environment (`staging`, `production`) with an
  automatic circuit-breaker action (not just an email alert) once the
  anonymous surface is live.

## Analytics Conventions
- Event naming: `<module>.<entity>.<action>` (e.g. `workitem.item.created`) —
  agree this convention **before** instrumentation begins, even though full
  analytics infrastructure is deferred to Beta (per the Engineering Readiness
  Review) so events aren't renamed later.
- No PII in analytics event payloads (ties to PRIVACY_COMPLIANCE.md
  classification table) — use internal IDs, not emails/names.

## Operational Readiness (go-live checklist)
Combine RELIABILITY_SRE.md's SLOs/runbooks and OBSERVABILITY_MONITORING.md's
alerting into one checklist before any public launch:
```
- [ ] SLOs defined for every deployable taking traffic (RELIABILITY_SRE.md)
- [ ] On-call responder identified; paging path tested
- [ ] Runbook exists for each deployable's top 3 likely failure modes
- [ ] Dashboards show request rate / error rate / latency / cost per deployable
- [ ] Budget alerts + hard cost ceiling configured (this file)
- [ ] Abuse controls load-tested if the surface is anonymous-accessible (AI_ENGINEERING.md)
- [ ] Rollback plan verified (TESTING_CI_CD.md)
- [ ] Privacy checklist passed if entering a regulated region (PRIVACY_COMPLIANCE.md)
```

## Risks if Ignored
Runaway cost from abuse traffic with no automatic circuit-breaker; ad-hoc,
inconsistent launches with no shared definition of "ready"; analytics event
taxonomy chaos once multiple modules start instrumenting independently.
EOF
}

# ----------------------------------------------------------------------------
#  MAIN
# ----------------------------------------------------------------------------
main() {
  hdr "Dotstrap Engineering Standards Generator v${SCRIPT_VERSION}"
  info "target: $DOCS_DIR"
  [[ $DRY_RUN -eq 1 ]] && warn "DRY RUN — no files will be written"
  [[ $FORCE  -eq 1 ]] && warn "FORCE — existing files may be overwritten (with prompt)"

  gen_readme
  gen_coding_standards
  gen_security
  gen_privacy_compliance
  gen_api_data_standards
  gen_client_standards
  gen_observability_monitoring
  gen_reliability_sre
  gen_testing_ci_cd
  gen_performance_scalability
  gen_ai_engineering
  gen_finops_operations

  hdr "Done"
  ok  "created:     $FILES_CREATED file(s)"
  log "skipped:     $FILES_SKIPPED file(s) (already existed)"
  [[ $FILES_OVERWRITTEN -gt 0 ]] && warn "overwritten: $FILES_OVERWRITTEN file(s)"
  ok  "new dirs:    $DIRS_CREATED"
  echo
  info "docs/engineering/ is the technical standards package (11 docs + index)."
  info "New here? Read docs/engineering/README.md first."
  info "Implementing a feature? Read only the RELEVANT standard(s) — see"
  info "docs/project/DEVELOPMENT_PLAYBOOK.md \"Relevant Engineering Standards\"."
}

main "$@"
