# ADR-001 — Identity & Region Model

- Status: Accepted (ratified by ARB, 2026-07-24)
- Date: 2026-07-24
- Deciders: Architecture Review Board (Final Authority)
- Supersedes: Conflicting statements in Constitution Ch. 3.16–3.17, 4.27, 7.25
- Related: ADR-002, ADR-004, ADR-007
- ARB Finding: C1 (Critical) — Accept with Modification

---

## Purpose
Define a single, unambiguous identity and data-residency model so that authentication, session
continuity, workspace switching, SSO, and regional data residency are all internally consistent and
implementable.

## Context
The Constitution asserts "Identity is global. Business data is regional" (Ch. 7.25) while
simultaneously describing **per-region, per-environment Firebase projects**
(`dotstrap-prod-in`, `dotstrap-prod-eu`, `dotstrap-prod-us`; Ch. 3.16, 4.27). Firebase
Authentication is **project-scoped**: a user in an EU project and a user in an IN project are
distinct principals with distinct UIDs. The Constitution's own invariant "A User must authenticate
before accessing a Workspace" (Ch. 6.23 #6) and the workspace-switching flow (Ch. 7.12) become
unimplementable across regions under a per-region auth model.

## Problem Statement
How does a single human identity authenticate once and access workspaces whose operational data may
reside in different regions, without (a) duplicating identities per region, (b) violating data
residency for business PII, or (c) prematurely building a custom identity provider?

## Decision
Adopt a **single global identity anchor with regional business-data sharding**:

1. **One global Firebase Authentication project** is the identity anchor ("who are you?"). It stores
   only low-sensitivity identity records: UID, primary email, linked auth providers, MFA enrollment.
2. **Business/operational data (including PII and all conversation content) is sharded by region**
   into separate regional Firestore/Storage/Cloud Run projects (`*-in`, `*-eu`, `*-us`). Every
   operational document carries `regionId`, `organizationId`, and `workspaceId`.
3. **`regionId` on the Workspace determines data residency.** A user's identity is global; the data
   they access is served from the workspace's region.
4. **Session tokens are platform JWTs** minted after Firebase authentication. The JWT carries:
   `sub` (global UID), `activeWorkspaceId`, `activeOrgId`, `regionId`, and cached
   role/permission claims (see ADR reference to M2). Tokens are short-lived (≤ 15 min access,
   refresh rotation).
5. **Workspace resolution** (Ch. 7.12): after global authentication, the Identity module resolves
   the user's memberships (a global index keyed by UID → {workspaceId, regionId, role}), presents
   workspace choices, and mints a workspace-scoped JWT pinned to that workspace's `regionId`. All
   subsequent business calls route to that region.
6. **A custom Identity Provider (SAML/SCIM/BYO-IdP) is NOT built now.** It is deferred to Enterprise
   Stage, where SAML/SCIM (Ch. 18.8–18.9) forces it. The global-anchor model is forward-compatible:
   the custom IdP later replaces Firebase Auth as the anchor without changing the regional data model.

### Residency classification
| Data | Residency | Store |
|---|---|---|
| Identity record (UID, email, providers, MFA) | Global | Global Firebase Auth project |
| Membership index (UID → workspace, region, role) | Global | Global Firestore (identity DB) |
| Workspace/Org business data, Profiles, Visitors, Conversations, Messages, Work Items, Attachments | Regional | Regional Firestore/Storage per `regionId` |
| Audit logs | Regional (co-located with the data they describe) | Regional Firestore |

## Alternatives Considered
1. **Per-region Firebase Auth projects (as originally implied).** Rejected: breaks single sign-on,
   duplicates identities, makes cross-region workspace switching impossible.
2. **Custom IdP from day one.** Rejected for MVP: significant engineering weight before PMF; not
   required until SAML/SCIM. Retained as the Enterprise-stage evolution path.
3. **Single global project for everything (auth + data).** Rejected: violates the data-residency
   promise (Ch. 3.17, 11.4) that regulated/EU business data stays in-region.

## Trade-offs
- (+) Single sign-on, clean workspace switching, forward-compatible with a future custom IdP.
- (+) Business PII residency preserved where it legally matters.
- (−) Identity records themselves are global (not region-pinned). Accepted: identity records are
  minimal and low-sensitivity; business PII — the regulated data — remains regional.
- (−) A cross-region membership index is global and must be highly available (it is on the login
  hot path). Mitigated by keeping it tiny (UID → membership pointers only).

## Consequences
- Every business repository requires `regionId` + `workspaceId` (ties to Engineering Principle 6/7).
- The Identity module is a distinct **bounded context** owning the global anchor and membership index
  (Appendix B/C).
- Region routing occurs at the API Gateway using the JWT's `regionId` claim (ADR-003).
- Right-to-erasure (G6) must delete the global identity record **and** cascade regional deletion.

## Migration Strategy
None required (pre-implementation). The model is defined before any Firebase project is created.
Future migration to a custom IdP: introduce the IdP as an OIDC provider federated into the existing
JWT-minting layer; the membership index and regional data model are unchanged.

## Implementation Notes
- Global project: `dotstrap-prod-global` (Auth + identity Firestore). Regional projects:
  `dotstrap-prod-{in,eu,us}` (business data). Same pattern for `dev`/`stage`.
- JWT signing keys in Secret Manager; 90-day rotation (ADR references M5).
- Membership writes emit `MembershipCreated`/`RoleUpdated` events via the outbox (ADR-007).
- Do not store business PII in the global project. Enforced by data-classification lint checks and
  security review (Appendix D, H).

## Future Evolution
- Enterprise Stage: replace/augment the anchor with a custom OIDC/SAML IdP; add SCIM provisioning.
- Scale Stage: add regional read replicas of the membership index for login latency.

## Affected Chapters
3.16, 3.17, 4.27, 6.23, 7.9, 7.11–7.13, 7.25, 14.6.
