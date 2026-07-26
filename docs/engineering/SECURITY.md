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
