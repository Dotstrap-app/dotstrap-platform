# Dotstrap Monorepo

> Enterprise-grade engineering workspace for **Dotstrap** — the AI-native Business
> Front Desk. Single home for all deployables, shared libraries, contracts,
> infrastructure, and documentation.

Status: **Engineering skeleton** (pre-business-logic). Everything implements the
FROZEN Architecture Package + Engineering Execution Plan. No business logic yet.

## Source of Truth (Immutable)
| Document | Location |
|---|---|
| Engineering Constitution | Dotstrap.md |
| Constitution Amendments | docs/architecture/constitution-amendments.md |
| ADR-001 … ADR-007 | docs/architecture/adr/ |
| Engineering Principles | docs/architecture/engineering-principles.md |
| Architecture Readiness Report | docs/architecture/readiness-report.md |
| Diagrams | docs/architecture/diagrams.md |
| Appendices A–L | docs/architecture/appendices.md |
| Engineering Execution Plan | docs/execution/ |

> If code and architecture disagree, architecture wins and the code is corrected.

## Layout
```
apps/{web,app}                     surfaces (Next.js SSR + Flutter) — ADR-006
services/{core,ai-gateway,conversation-engine}  deployables (exactly three) — ADR-003
packages/*                         platform substrate + shared libs
contracts/{openapi,events,errors}  API + event source of truth — ADR-007
design-tokens/                     tokens only (H2)
infra/                             Terraform + emulators — ADR-001/003
config/                            environment configuration
scripts/                           bootstrap/setup/doctor/lint/test/dev/release
docs/                              architecture (frozen) + execution + templates
.github/                           CI/CD, CODEOWNERS, templates
```

## Quick Start
```bash
./scripts/doctor.sh        # Windows: .\scripts\doctor.ps1
./scripts/bootstrap.sh     # Windows: .\scripts\bootstrap.ps1
./scripts/dev.sh           # Windows: .\scripts\dev.ps1
```

## Guardrails (enforced in CI)
- Three deployables only (ADR-003); 15 bounded modules, never merged/split (Appendix B/C).
- Repository-only persistence (Principle 6). Tenant isolation code-enforced (H3).
- Events via transactional outbox (ADR-007). AI only via ai-gateway (ADR-004).
- Anonymous surface metered (ADR-005). No new technologies (Ch.4).
