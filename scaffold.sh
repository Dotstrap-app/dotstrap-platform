#!/usr/bin/env bash
# =============================================================================
#  Dotstrap Engineering Workspace Generator
#  File:    scaffold.sh
#  Purpose: Idempotently generate the COMPLETE engineering skeleton (folders +
#           placeholder files) for the Dotstrap monorepo, exactly matching the
#           FROZEN Architecture Package + Engineering Execution Plan.
#
#  This script writes NO business logic. It only creates the engineering
#  skeleton a senior platform team would create before the first line of
#  application code.
#
#  RULES HONORED:
#    * Idempotent               — safe to re-run; existing files are skipped.
#    * OS detection             — Windows (Git Bash/WSL), Linux, macOS.
#    * Prerequisite validation  — checks required tooling, warns on missing.
#    * Never overwrites         — user code is never clobbered without --force
#                                 (and --force still prompts unless --yes).
#    * Creates folders          — full hierarchy per ADR-003 topology.
#    * Generates placeholders   — every folder gets a README; every module gets
#                                 domain/application/infrastructure/interfaces/
#                                 tests/documentation placeholders.
#    * Configures git + hooks   — optional, guarded, non-destructive.
#
#  ARCHITECTURE GUARDRAILS BAKED IN:
#    * Exactly THREE deployables: core, ai-gateway, conversation-engine (ADR-003)
#    * 15 bounded modules in core — never merged/split (Appendix B/C)
#    * Repository-only persistence (Principle 6)
#    * Events via transactional outbox (ADR-007)
#    * AI only via ai-gateway, residency-first (ADR-004)
#    * Anonymous surface metered (ADR-005)
#    * No new technologies (Constitution Ch.4)
#
#  USAGE:
#    ./scaffold.sh [--force] [--yes] [--dry-run] [--no-git] [--help]
#
#  FLAGS:
#    --force    Overwrite existing files (still prompts unless --yes).
#    --yes      Assume "yes" to all prompts (non-interactive/CI).
#    --dry-run  Print what would happen; write nothing.
#    --no-git   Skip git init / hook configuration.
#    --help     Show usage and exit.
# =============================================================================

set -euo pipefail

# ----------------------------------------------------------------------------
# 0. Constants + flag parsing
# ----------------------------------------------------------------------------
readonly SCRIPT_VERSION="1.0.0"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly ROOT_DIR

FORCE=0
ASSUME_YES=0
DRY_RUN=0
DO_GIT=1

FILES_CREATED=0
FILES_SKIPPED=0
FILES_OVERWRITTEN=0
DIRS_CREATED=0

usage() {
  sed -n '2,40p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
  exit 0
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --force)   FORCE=1 ;;
    --yes|-y)  ASSUME_YES=1 ;;
    --dry-run) DRY_RUN=1 ;;
    --no-git)  DO_GIT=0 ;;
    --help|-h) usage ;;
    *) echo "Unknown flag: $1 (use --help)"; exit 2 ;;
  esac
  shift
done

# ----------------------------------------------------------------------------
# 1. Pretty logging
# ----------------------------------------------------------------------------
if [[ -t 1 ]]; then
  C_RESET="\033[0m"; C_DIM="\033[2m"; C_GREEN="\033[32m"; C_YELLOW="\033[33m"
  C_BLUE="\033[34m"; C_RED="\033[31m"; C_BOLD="\033[1m"
else
  C_RESET=""; C_DIM=""; C_GREEN=""; C_YELLOW=""; C_BLUE=""; C_RED=""; C_BOLD=""
fi

log()  { printf "%b\n" "${C_DIM}·${C_RESET} $*"; }
info() { printf "%b\n" "${C_BLUE}ℹ${C_RESET} $*"; }
ok()   { printf "%b\n" "${C_GREEN}✔${C_RESET} $*"; }
warn() { printf "%b\n" "${C_YELLOW}⚠${C_RESET} $*"; }
err()  { printf "%b\n" "${C_RED}x${C_RESET} $*" >&2; }
hdr()  { printf "\n%b\n" "${C_BOLD}${C_BLUE}▓▓ $* ${C_RESET}"; }

# ----------------------------------------------------------------------------
# 2. OS detection
# ----------------------------------------------------------------------------
detect_os() {
  local uname_s; uname_s="$(uname -s 2>/dev/null || echo unknown)"
  case "$uname_s" in
    Linux*)   if grep -qi microsoft /proc/version 2>/dev/null; then echo "wsl"; else echo "linux"; fi ;;
    Darwin*)  echo "macos" ;;
    MINGW*|MSYS*|CYGWIN*) echo "windows" ;;
    *) echo "unknown" ;;
  esac
}
OS="$(detect_os)"; readonly OS

# ----------------------------------------------------------------------------
# 3. Prerequisite validation (warn-only; scaffold never blocks on tooling)
# ----------------------------------------------------------------------------
check_prereqs() {
  hdr "Validating prerequisites (host: ${OS})"
  local -a required=(git node)
  local -a optional=(pnpm flutter terraform gcloud firebase docker jq)
  local missing_required=0

  for bin in "${required[@]}"; do
    if command -v "$bin" >/dev/null 2>&1; then
      ok "$bin — $("$bin" --version 2>/dev/null | head -n1)"
    else
      err "$bin is REQUIRED and not found"
      missing_required=1
    fi
  done

  for bin in "${optional[@]}"; do
    if command -v "$bin" >/dev/null 2>&1; then
      ok "$bin — present"
    else
      warn "$bin not found (needed later; see docs/execution). Skipping."
    fi
  done

  if [[ $missing_required -eq 1 ]]; then
    err "Install required tooling before running (see README Quick Start)."
    [[ $DRY_RUN -eq 0 ]] && exit 1
  fi
}

# ----------------------------------------------------------------------------
# 4. Core file/dir writers (idempotent, non-destructive)
# ----------------------------------------------------------------------------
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

# write_file <path>  (content is read from STDIN via heredoc)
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
      cat >/dev/null   # consume heredoc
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

# readme <path> <title> <body...>  — every folder gets one (quality rule)
readme() {
  local path="$1"; shift
  local title="$1"; shift
  write_file "$path" <<EOF
# ${title}

> Part of the Dotstrap monorepo. Implements the FROZEN Architecture Package.
> This folder is an engineering skeleton — no business logic yet.

$*

---
_Do not modify architecture here. Source of truth: \`docs/architecture/\`._
EOF
}

# ============================================================================
#  SECTION A — Root workspace config
# ============================================================================
gen_root() {
  hdr "Root workspace configuration"

  # ---- Top-level README ----
  write_file "$ROOT_DIR/README.md" <<'EOF'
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
EOF

  # ---- package.json (pnpm workspace root) ----
  write_file "$ROOT_DIR/package.json" <<'EOF'
{
  "//path": "package.json — pnpm workspace root. Owner: PLT.",
  "//note": "Orchestrates TS/JS. Dart + Terraform use their own toolchains via /scripts.",
  "name": "dotstrap",
  "private": true,
  "version": "0.0.0",
  "description": "Dotstrap monorepo — AI-native Business Front Desk. Engineering skeleton.",
  "license": "UNLICENSED",
  "packageManager": "pnpm@9.0.0",
  "engines": { "node": ">=20.11.0", "pnpm": ">=9.0.0" },
  "scripts": {
    "bootstrap": "node ./scripts/lib/run.mjs bootstrap",
    "setup": "node ./scripts/lib/run.mjs setup",
    "doctor": "node ./scripts/lib/run.mjs doctor",
    "lint": "node ./scripts/lib/run.mjs lint",
    "test": "node ./scripts/lib/run.mjs test",
    "dev": "node ./scripts/lib/run.mjs dev",
    "release": "node ./scripts/lib/run.mjs release",
    "validate:architecture": "node ./scripts/validate/index.mjs"
  },
  "devDependencies": {
    "//": "TODO(PLT): pin eslint, typescript, vitest, prettier in Phase 1."
  }
}
EOF

  # ---- pnpm workspace ----
  write_file "$ROOT_DIR/pnpm-workspace.yaml" <<'EOF'
# Path: pnpm-workspace.yaml | Owner: PLT
# Members align with the approved topology (ADR-003). Flutter + Terraform excluded
# (own toolchains). Do NOT add members without an architecture note.
packages:
  - "packages/*"
  - "services/core"
  - "services/ai-gateway"
  - "services/conversation-engine"
  - "apps/web"
  - "contracts"
  - "design-tokens"
EOF

  # ---- tsconfig.base.json ----
  write_file "$ROOT_DIR/tsconfig.base.json" <<'EOF'
{
  "//": "Path: tsconfig.base.json — strict TS baseline (Principle 18). Owner: PLT.",
  "compilerOptions": {
    "target": "ES2022",
    "lib": ["ES2022"],
    "module": "NodeNext",
    "moduleResolution": "NodeNext",
    "strict": true,
    "noUncheckedIndexedAccess": true,
    "exactOptionalPropertyTypes": true,
    "noImplicitOverride": true,
    "noFallthroughCasesInSwitch": true,
    "noUnusedLocals": true,
    "noUnusedParameters": true,
    "forceConsistentCasingInFileNames": true,
    "esModuleInterop": true,
    "skipLibCheck": true,
    "declaration": true,
    "sourceMap": true,
    "composite": true,
    "incremental": true,
    "baseUrl": ".",
    "paths": {
      "@dotstrap/platform-substrate": ["packages/platform-substrate/src/index.ts"],
      "@dotstrap/observability": ["packages/observability/src/index.ts"],
      "@dotstrap/logging": ["packages/logging/src/index.ts"],
      "@dotstrap/feature-flags": ["packages/feature-flags/src/index.ts"],
      "@dotstrap/contracts-client": ["packages/contracts-client/src/index.ts"]
    }
  },
  "exclude": ["node_modules", "dist", "build", "**/*.test.ts"]
}
EOF

  # ---- .gitignore ----
  write_file "$ROOT_DIR/.gitignore" <<'EOF'
# Path: .gitignore | Owner: PLT | Secrets NEVER in git (M5) — this is defense-in-depth.
node_modules/
.pnpm-store/
.dart_tool/
.pub-cache/
dist/
build/
out/
.next/
coverage/
*.tsbuildinfo
.env
.env.*
!.env.example
!config/env/*.example.json
*.pem
*.key
service-account*.json
.terraform/
*.tfstate
*.tfstate.*
*.tfvars
!*.tfvars.example
.firebase/
*-debug.log
emulator-data/
.idea/
.vscode/*
!.vscode/extensions.json
!.vscode/settings.shared.json
.DS_Store
Thumbs.db
apps/app/build/
*.log
.scratch/
tmp/
EOF

  # ---- .gitattributes ----
  write_file "$ROOT_DIR/.gitattributes" <<'EOF'
# Path: .gitattributes | Owner: PLT
* text=auto eol=lf
*.ps1 text eol=crlf
*.psm1 text eol=crlf
*.sh text eol=lf
*.png binary
*.jpg binary
*.woff2 binary
packages/contracts-client/src/generated/** linguist-generated=true
design-tokens/build/** linguist-generated=true
EOF

  # ---- .editorconfig ----
  write_file "$ROOT_DIR/.editorconfig" <<'EOF'
# Path: .editorconfig | Owner: PLT
root = true
[*]
charset = utf-8
end_of_line = lf
insert_final_newline = true
trim_trailing_whitespace = true
indent_style = space
indent_size = 2
[*.md]
trim_trailing_whitespace = false
[*.ps1]
indent_size = 4
[Makefile]
indent_style = tab
EOF

  # ---- Prettier / ESLint / commitlint ----
  write_file "$ROOT_DIR/.prettierrc.json" <<'EOF'
{ "printWidth": 100, "singleQuote": true, "semi": true, "trailingComma": "all", "tabWidth": 2, "endOfLine": "lf" }
EOF

  write_file "$ROOT_DIR/.eslintrc.cjs" <<'EOF'
/* Path: .eslintrc.cjs | Owner: PLT + SEC
 * Hosts architecture-guardrail rules: no direct datastore access (Principle 6),
 * AI SDKs only in ai-gateway (ADR-004). TODO(PLT): full rule set in Phase 1. */
module.exports = {
  root: true,
  rules: {
    'no-restricted-imports': ['error', { patterns: [
      { group: ['@anthropic-ai/*','openai','@google/generative-ai'],
        message: 'AI SDKs only inside services/ai-gateway (ADR-004).' },
      { group: ['@google-cloud/firestore','firebase-admin/firestore'],
        message: 'No direct datastore access (Principle 6). Use the repository.' },
    ] }],
  },
  overrides: [
    { files: ['packages/platform-substrate/src/repository/**'], rules: { 'no-restricted-imports': 'off' } },
    { files: ['services/ai-gateway/src/providers/**'], rules: { 'no-restricted-imports': 'off' } },
  ],
};
EOF

  write_file "$ROOT_DIR/commitlint.config.cjs" <<'EOF'
/* Path: commitlint.config.cjs | Owner: PLT | Conventional Commits (Exec §19). */
module.exports = {
  extends: ['@commitlint/config-conventional'],
  rules: { 'scope-enum': [1, 'always', [
    'core','ai-gateway','conversation-engine','web','app',
    'platform','observability','logging','feature-flags','contracts',
    'identity','organization','workspace','profile','skill','conversation',
    'workitem','task','notification','analytics','search-indexer','integration',
    'billing','audit','infra','ci','docs','scripts','tokens','deps',
  ]] },
};
EOF

  # ---- node version pins ----
  write_file "$ROOT_DIR/.nvmrc" <<'EOF'
20.11.0
EOF
  write_file "$ROOT_DIR/.node-version" <<'EOF'
20.11.0
EOF

  # ---- shared VS Code config ----
  write_file "$ROOT_DIR/.vscode/extensions.json" <<'EOF'
{ "recommendations": ["dbaeumer.vscode-eslint","esbenp.prettier-vscode","dart-code.dart-code","dart-code.flutter","hashicorp.terraform","redhat.vscode-yaml","editorconfig.editorconfig","gruntfuggly.todo-tree"] }
EOF
  write_file "$ROOT_DIR/.vscode/settings.shared.json" <<'EOF'
{
  "editor.formatOnSave": true,
  "editor.defaultFormatter": "esbenp.prettier-vscode",
  "files.eol": "\n",
  "todo-tree.general.tags": ["TODO","FIXME","ADR","SECURITY","TENANCY"]
}
EOF

  write_file "$ROOT_DIR/.tool-versions" <<'EOF'
# Path:    .tool-versions  (asdf/mise)
# Purpose: Pin toolchain versions for reproducibility (Principle 18).
# Owner:   PLT
nodejs 20.11.0
pnpm 9.0.0
# TODO(PLT): pin flutter, terraform, gcloud SDK during Phase 0.
EOF

  write_file "$ROOT_DIR/.env.example" <<'EOF'
# Path:    .env.example
# Purpose: Template for local env. Copy to .env (gitignored). NO real secrets.
# Owner:   PLT + SEC
# Rule:    Real secrets live ONLY in Secret Manager, 90-day rotation (M5).
#
# --- Local emulator config (see infra/emulators) ---
DOTSTRAP_ENV=local
GCP_PROJECT_GLOBAL=dotstrap-local-global
GCP_PROJECT_REGION=dotstrap-local-eu
DOTSTRAP_REGION_ID=eu
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080
PUBSUB_EMULATOR_HOST=127.0.0.1:8085
FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099
# TODO(PLT): add per-service local ports in Phase 1.
EOF

  write_file "$ROOT_DIR/Makefile" <<'EOF'
# Path:    Makefile
# Purpose: Convenience aliases over /scripts (cross-platform entrypoints).
# Owner:   PLT
.PHONY: bootstrap setup doctor lint test dev release validate
bootstrap: ; ./scripts/bootstrap.sh
setup:     ; ./scripts/setup.sh
doctor:    ; ./scripts/doctor.sh
lint:      ; ./scripts/lint.sh
test:      ; ./scripts/test.sh
dev:       ; ./scripts/dev.sh
release:   ; ./scripts/release.sh
validate:  ; node ./scripts/validate/index.mjs
EOF

  readme "$ROOT_DIR/docs/README.md" "Documentation Root" \
"| Area | Location |
|---|---|
| Architecture (FROZEN) | \`architecture/\` |
| Execution plan | \`execution/\` |
| Runbook templates | \`templates/runbooks/\` |
| Release templates | \`templates/releases/\` |
| Security templates | \`templates/security/\` |
| Doc templates | \`templates/docs/\` |"
}

# ============================================================================
#  SECTION B — .github (CI/CD, templates, governance)
# ============================================================================
gen_github() {
  hdr ".github — CI/CD, workflows, templates"

  write_file "$ROOT_DIR/.github/CODEOWNERS" <<'EOF'
# Path:  .github/CODEOWNERS
# Purpose: Route reviews by the Domain Ownership Matrix (Appendix C).
# Owner:  PLT
# NOTE:  Replace @dotstrap/<team> placeholders with real GitHub team slugs.
*                                 @dotstrap/platform
/docs/architecture/               @dotstrap/architecture-board
/Dotstrap.md                      @dotstrap/architecture-board
/contracts/                       @dotstrap/platform @dotstrap/core-domain
/packages/platform-substrate/     @dotstrap/platform
/services/core/                   @dotstrap/core-domain
/services/core/modules/identity/  @dotstrap/identity
/services/core/modules/audit/     @dotstrap/security
/services/ai-gateway/             @dotstrap/ai
/services/conversation-engine/    @dotstrap/ai @dotstrap/security
/apps/web/                        @dotstrap/marketing-web
/apps/app/                        @dotstrap/flutter-app
/infra/                           @dotstrap/platform @dotstrap/sre
/.github/                         @dotstrap/platform
/scripts/validate/                @dotstrap/platform @dotstrap/security
EOF

  # ---- CI workflow ----
  write_file "$ROOT_DIR/.github/workflows/ci.yml" <<'EOF'
# Path:    .github/workflows/ci.yml
# Purpose: Primary CI gate. Runs on every PR. Enforces the quality + guardrail
#          gates from Execution Plan §10/§11 and §15 (security).
# Owner:   PLT
# TODO(PLT): implement job steps as packages gain real code (Phase 1+).
name: CI
on:
  pull_request:
  push:
    branches: [main]
jobs:
  validate-architecture:
    name: Architecture guardrails (FROZEN)
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      # These scripts fail the build on any architecture violation.
      - run: node ./scripts/validate/index.mjs
      # TODO(PLT): boundaries, no-direct-datastore, event-schema, structure.
  lint:
    name: Lint + format
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - run: ./scripts/lint.sh   # TODO(PLT): wire eslint/prettier in Phase 1
  test:
    name: Unit + contract + tenant-isolation (H3, required)
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - run: ./scripts/test.sh   # TODO(QA): cross-tenant leak tests are a REQUIRED gate
  contracts:
    name: Contract + event-schema compatibility (ADR-007)
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - run: node ./scripts/validate/check-event-schemas.mjs
EOF

  # ---- Security workflow ----
  write_file "$ROOT_DIR/.github/workflows/security.yml" <<'EOF'
# Path:    .github/workflows/security.yml
# Purpose: Security gates — secret scanning + dependency scanning (Exec §15).
# Owner:   SEC
# Note:    SBOM generation is DEFERRED to Growth (M1) — do NOT add it now.
name: Security
on: [pull_request, push]
jobs:
  secret-scan:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      # TODO(SEC): wire gitleaks/trufflehog in Phase 3.
  dependency-scan:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      # TODO(SEC): wire dependency vulnerability scan in Phase 3.
EOF

  # ---- Deploy workflow (per-deployable) ----
  write_file "$ROOT_DIR/.github/workflows/deploy.yml" <<'EOF'
# Path:    .github/workflows/deploy.yml
# Purpose: Per-deployable, per-region deployment (ADR-003 §12.31). Progressive
#          delivery with canary + rollback (Exec §11).
# Owner:   PLT + SRE
# Deployables (exactly three): core, ai-gateway, conversation-engine.
name: Deploy
on:
  workflow_dispatch:
    inputs:
      service:
        description: Deployable to release
        type: choice
        options: [core, ai-gateway, conversation-engine]
      region:
        description: Target region
        type: choice
        options: [eu, us, in]
jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      # TODO(SRE): build container, push, deploy to Cloud Run in the chosen
      #            region, canary, then promote. min-instances>=1 for
      #            ai-gateway + conversation-engine (G8). Rollback on SLO breach.
EOF

  # ---- Dependabot ----
  write_file "$ROOT_DIR/.github/dependabot.yml" <<'EOF'
# Path:    .github/dependabot.yml
# Purpose: Automated, pinned dependency updates (Exec §18 / Ch.20.13).
# Owner:   PLT
version: 2
updates:
  - package-ecosystem: npm
    directory: "/"
    schedule: { interval: weekly }
  - package-ecosystem: pub
    directory: "/apps/app"
    schedule: { interval: weekly }
  - package-ecosystem: terraform
    directory: "/infra"
    schedule: { interval: weekly }
  - package-ecosystem: github-actions
    directory: "/"
    schedule: { interval: weekly }
EOF

  # ---- PR template ----
  write_file "$ROOT_DIR/.github/PULL_REQUEST_TEMPLATE.md" <<'EOF'
<!-- Path: .github/PULL_REQUEST_TEMPLATE.md | Owner: PLT -->
## What & why
<!-- Link the phase (docs/execution/phases.md) and issue. -->

## Architecture compliance (FROZEN — all must be true)
- [ ] No ADR / Constitution / architecture doc modified.
- [ ] No new technology introduced (Ch.4).
- [ ] Module boundaries respected — no merges/splits (ADR-003, Appendix B).
- [ ] Persistence only via tenant-scoped repository (Principle 6).
- [ ] Events emitted via transactional outbox + versioned schema (ADR-007).
- [ ] AI access only through ai-gateway (ADR-004), if applicable.
- [ ] Anonymous surface changes keep abuse controls intact (ADR-005), if applicable.

## Definition of Done (Diagrams §7.3 security checklist)
- [ ] Input validated at boundary; output sanitized.
- [ ] Tenant isolation test added/passing (H3).
- [ ] AuthZ enforced server-side; sensitive ops re-verified (M2).
- [ ] No secrets in code/config (M5).
- [ ] Tests pass (unit + contract + relevant gates).
- [ ] Docs updated (Principle 19).

## Testing
<!-- What was tested and how. -->
EOF

  # ---- Issue templates ----
  write_file "$ROOT_DIR/.github/ISSUE_TEMPLATE/config.yml" <<'EOF'
# Path: .github/ISSUE_TEMPLATE/config.yml | Owner: PLT
blank_issues_enabled: false
contact_links:
  - name: Architecture question
    url: https://example.invalid/architecture
    about: Architecture is FROZEN. Changes require an ADR via the Governance Board.
EOF

  write_file "$ROOT_DIR/.github/ISSUE_TEMPLATE/feature.yml" <<'EOF'
# Path: .github/ISSUE_TEMPLATE/feature.yml | Owner: PLT
name: Feature / task
description: Implementation work within the approved architecture.
labels: [feature]
body:
  - type: input
    id: phase
    attributes: { label: Execution phase, description: See docs/execution/phases.md }
  - type: dropdown
    id: module
    attributes:
      label: Owning module (Appendix C)
      options: [identity, organization, workspace, profile, skill, conversation, workitem, task, notification, analytics, search-indexer, integration, billing, audit, ai-gateway, conversation-engine, web, app, platform, infra]
  - type: textarea
    id: acceptance
    attributes: { label: Acceptance criteria }
EOF

  write_file "$ROOT_DIR/.github/ISSUE_TEMPLATE/bug.yml" <<'EOF'
# Path: .github/ISSUE_TEMPLATE/bug.yml | Owner: QA
name: Bug
description: Something violates expected behavior (not architecture).
labels: [bug]
body:
  - type: textarea
    id: expected
    attributes: { label: Expected }
  - type: textarea
    id: actual
    attributes: { label: Actual }
  - type: input
    id: error-code
    attributes: { label: Error code (Appendix F, if any) }
EOF

  write_file "$ROOT_DIR/.github/ISSUE_TEMPLATE/tech_debt.yml" <<'EOF'
# Path: .github/ISSUE_TEMPLATE/tech_debt.yml | Owner: PLT
# Purpose: Track deliberate debt per Tech Debt Policy (Exec §18).
# Rule:    Debt may NOT violate any ADR/Principle/Amendment. Items on the
#          never-debt list are prohibited.
name: Tech debt
description: A deliberate, architecture-compliant shortcut to be repaid.
labels: [tech-debt]
body:
  - type: textarea
    id: reason
    attributes: { label: Reason for the shortcut }
  - type: textarea
    id: target
    attributes: { label: Correct target state }
  - type: input
    id: milestone
    attributes: { label: Remediation milestone (M0–M7) }
EOF
}

# ============================================================================
#  SECTION C — /scripts (bootstrap, setup, doctor, lint, test, dev, release)
# ============================================================================
gen_scripts() {
  hdr "/scripts — bootstrap + dev tooling (ps1 + sh)"

  readme "$ROOT_DIR/scripts/README.md" "Engineering Scripts" \
"Cross-platform entrypoints. Each has a \`.sh\` (Linux/macOS/WSL/Git-Bash) and a
\`.ps1\` (Windows) twin with identical behavior.

| Script | Purpose |
|---|---|
| bootstrap | Full first-time workspace setup (idempotent) |
| setup | Install/refresh dependencies |
| doctor | Validate prerequisites + environment |
| lint | Lint + format + architecture guardrails |
| test | Unit + contract + tenant-isolation gates |
| dev | Start local emulators + watchers |
| release | Staged, per-deployable release (Exec §19) |

\`scripts/validate/\` holds architecture-validation scripts (run in CI).
\`scripts/lib/\` holds shared helpers."

  # A tiny cross-platform dispatcher used by root package.json
  write_file "$ROOT_DIR/scripts/lib/run.mjs" <<'EOF'
// Path:    scripts/lib/run.mjs
// Purpose: Node dispatcher so `pnpm <task>` calls the OS-correct script.
// Owner:   PLT
// TODO(PLT): expand mapping as scripts gain real behavior.
import { spawnSync } from 'node:child_process';
import { platform } from 'node:os';
const task = process.argv[2];
if (!task) { console.error('usage: run.mjs <task>'); process.exit(2); }
const isWin = platform() === 'win32';
const cmd = isWin ? 'pwsh' : 'bash';
const file = isWin ? `scripts/${task}.ps1` : `scripts/${task}.sh`;
const args = isWin ? ['-File', file] : [file];
const r = spawnSync(cmd, args, { stdio: 'inherit' });
process.exit(r.status ?? 1);
EOF

  # Shared bash lib
  write_file "$ROOT_DIR/scripts/lib/common.sh" <<'EOF'
#!/usr/bin/env bash
# Path:    scripts/lib/common.sh
# Purpose: Shared helpers for all *.sh scripts (logging, os, guards).
# Owner:   PLT
set -euo pipefail
c_ok(){ printf "\033[32m✔\033[0m %s\n" "$*"; }
c_warn(){ printf "\033[33m⚠\033[0m %s\n" "$*"; }
c_err(){ printf "\033[31m✗\033[0m %s\n" "$*" >&2; }
c_info(){ printf "\033[34mℹ\033[0m %s\n" "$*"; }
os_detect(){ case "$(uname -s)" in Linux*) grep -qi microsoft /proc/version 2>/dev/null && echo wsl || echo linux;; Darwin*) echo macos;; MINGW*|MSYS*|CYGWIN*) echo windows;; *) echo unknown;; esac; }
need(){ command -v "$1" >/dev/null 2>&1 || { c_err "missing: $1"; return 1; }; }
EOF

  # Shared powershell lib
  write_file "$ROOT_DIR/scripts/lib/common.ps1" <<'EOF'
# Path:    scripts/lib/common.ps1
# Purpose: Shared helpers for all *.ps1 scripts.
# Owner:   PLT
$ErrorActionPreference = 'Stop'
function Write-Ok($m){ Write-Host "✔ $m" -ForegroundColor Green }
function Write-WarnMsg($m){ Write-Host "⚠ $m" -ForegroundColor Yellow }
function Write-ErrMsg($m){ Write-Host "✗ $m" -ForegroundColor Red }
function Write-Info($m){ Write-Host "ℹ $m" -ForegroundColor Cyan }
function Test-Tool($n){ if(-not (Get-Command $n -ErrorAction SilentlyContinue)){ Write-WarnMsg "missing: $n"; return $false }; return $true }
EOF

  # Helper to emit a matched sh/ps1 pair with a shared purpose comment
  emit_pair() {
    local name="$1" purpose="$2" sh_body="$3" ps_body="$4"
    write_file "$ROOT_DIR/scripts/${name}.sh" <<EOF
#!/usr/bin/env bash
# Path:    scripts/${name}.sh
# Purpose: ${purpose}
# Owner:   PLT
# Notes:   Idempotent. OS-aware via scripts/lib/common.sh. Placeholder body —
#          fill in during the referenced execution phase.
source "\$(dirname "\$0")/lib/common.sh"
OS="\$(os_detect)"
c_info "[${name}] host=\${OS}"
${sh_body}
EOF
    write_file "$ROOT_DIR/scripts/${name}.ps1" <<EOF
# Path:    scripts/${name}.ps1
# Purpose: ${purpose}
# Owner:   PLT
# Notes:   Idempotent. Windows twin of ${name}.sh.
. "\$PSScriptRoot/lib/common.ps1"
Write-Info "[${name}] host=windows"
${ps_body}
EOF
  }

  emit_pair "bootstrap" "First-time, idempotent workspace setup (calls doctor, setup, hooks)." \
'need git || true
c_info "running doctor…"; "$(dirname "$0")/doctor.sh" || c_warn "doctor reported issues"
c_info "running setup…";  "$(dirname "$0")/setup.sh"  || c_warn "setup incomplete"
# TODO(PLT): configure git hooks (commit-msg -> commitlint, pre-commit -> lint)
c_ok "bootstrap complete"' \
'Write-Info "running doctor…"; & "$PSScriptRoot/doctor.ps1"
Write-Info "running setup…";  & "$PSScriptRoot/setup.ps1"
# TODO(PLT): configure git hooks
Write-Ok "bootstrap complete"'

  emit_pair "setup" "Install/refresh dependencies where appropriate (pnpm, flutter pub)." \
'if command -v pnpm >/dev/null 2>&1; then c_info "pnpm install (TODO: enable when packages have deps)"; else c_warn "pnpm not found"; fi
# TODO(APP): (cd apps/app && flutter pub get) when pubspec has deps
c_ok "setup done"' \
'if(Test-Tool pnpm){ Write-Info "pnpm install (TODO)" } else { Write-WarnMsg "pnpm not found" }
Write-Ok "setup done"'

  emit_pair "doctor" "Validate prerequisites + environment health." \
'fail=0
for t in git node; do need "$t" || fail=1; done
for t in pnpm flutter terraform gcloud firebase docker jq; do command -v "$t" >/dev/null 2>&1 && c_ok "$t" || c_warn "$t missing (needed later)"; done
[ "$fail" -eq 0 ] && c_ok "doctor OK" || { c_err "missing required tools"; exit 1; }' \
'$fail=0
foreach($t in @("git","node")){ if(-not (Test-Tool $t)){ $fail=1 } else { Write-Ok $t } }
foreach($t in @("pnpm","flutter","terraform","gcloud","firebase","docker","jq")){ Test-Tool $t | Out-Null }
if($fail -eq 0){ Write-Ok "doctor OK" } else { Write-ErrMsg "missing required tools"; exit 1 }'

  emit_pair "lint" "Lint + format + run architecture guardrail validators." \
'# TODO(PLT): eslint + prettier + dart format in Phase 1
node ./scripts/validate/index.mjs || { c_err "architecture validation failed"; exit 1; }
c_ok "lint complete"' \
'node ./scripts/validate/index.mjs; if($LASTEXITCODE -ne 0){ Write-ErrMsg "architecture validation failed"; exit 1 }
Write-Ok "lint complete"'

  emit_pair "test" "Unit + contract + tenant-isolation (H3) gates." \
'# TODO(QA): vitest for TS, flutter test for app. Cross-tenant isolation tests
#           are a REQUIRED gate (H3) — build must fail on any leak.
c_info "no tests yet (skeleton)"; c_ok "test complete"' \
'Write-Info "no tests yet (skeleton)"; Write-Ok "test complete"'

  emit_pair "dev" "Start local emulators (Firestore, Pub/Sub, Auth) + watchers." \
'command -v firebase >/dev/null 2>&1 && c_info "TODO: firebase emulators:start --config infra/emulators/firebase.json" || c_warn "firebase CLI missing"
# TODO(PLT): start pnpm watchers for core/ai-gateway/conversation-engine
c_ok "dev environment (placeholder) ready"' \
'if(Test-Tool firebase){ Write-Info "TODO: firebase emulators:start" } else { Write-WarnMsg "firebase CLI missing" }
Write-Ok "dev environment (placeholder) ready"'

  emit_pair "release" "Staged, per-deployable, per-region release (Exec §19)." \
'# TODO(SRE): implement staged GA (eu -> us -> in). Each region requires >=1
#            permitted AI provider (ADR-004). Flag-gated + rollbackable.
c_warn "release is a guarded placeholder — see docs/templates/releases"' \
'Write-WarnMsg "release is a guarded placeholder — see docs/templates/releases"'
}

# ============================================================================
#  SECTION D — Architecture validation scripts (CI guardrails)
# ============================================================================
gen_validators() {
  hdr "scripts/validate — architecture guardrails"

  readme "$ROOT_DIR/scripts/validate/README.md" "Architecture Validation" \
"These scripts fail CI when the codebase drifts from the FROZEN architecture.
They are the automated conscience of the Engineering Principles.

| Script | Enforces |
|---|---|
| check-module-boundaries.mjs | ADR-003: modules use published interfaces only; AI SDKs only in ai-gateway |
| check-no-direct-datastore.mjs | Principle 6: persistence only via repository |
| check-event-schemas.mjs | ADR-007: events match the versioned schema registry |
| check-folder-structure.mjs | Every module has domain/application/infrastructure/interfaces/tests/documentation |
| index.mjs | Runs all of the above |"

  write_file "$ROOT_DIR/scripts/validate/index.mjs" <<'EOF'
// Path:    scripts/validate/index.mjs
// Purpose: Run every architecture guardrail; non-zero exit fails CI.
// Owner:   PLT + SEC
import { spawnSync } from 'node:child_process';
const checks = [
  'check-folder-structure.mjs',
  'check-module-boundaries.mjs',
  'check-no-direct-datastore.mjs',
  'check-event-schemas.mjs',
];
let failed = 0;
for (const c of checks) {
  const r = spawnSync('node', [`scripts/validate/${c}`], { stdio: 'inherit' });
  if ((r.status ?? 1) !== 0) failed++;
}
if (failed) { console.error(`\n${failed} architecture check(s) failed.`); process.exit(1); }
console.log('All architecture guardrails passed.');
EOF

  write_file "$ROOT_DIR/scripts/validate/check-folder-structure.mjs" <<'EOF'
// Path:    scripts/validate/check-folder-structure.mjs
// Purpose: Assert every core module has the mandated internal layers
//          (domain/application/infrastructure/interfaces/tests/documentation)
//          and that exactly the 15 approved modules exist (Appendix B/C).
// Owner:   PLT
// TODO(PLT): implement fs checks in Phase 1. Skeleton returns success.
const MODULES = ['identity','organization','workspace','profile','skill','conversation','workitem','task','notification','analytics','search-indexer','integration','billing','audit'];
const LAYERS = ['domain','application','infrastructure','interfaces','tests','documentation'];
console.log(`[structure] would verify ${MODULES.length} modules × ${LAYERS.length} layers`);
process.exit(0);
EOF

  write_file "$ROOT_DIR/scripts/validate/check-module-boundaries.mjs" <<'EOF'
// Path:    scripts/validate/check-module-boundaries.mjs
// Purpose: Enforce ADR-003 import boundaries — a module may import another
//          module's published interface only, never its internals/datastore;
//          AI provider SDKs only inside services/ai-gateway (ADR-004).
// Owner:   PLT + SEC
// TODO(PLT): implement import graph scan in Phase 1.
console.log('[boundaries] would scan import graph for cross-module violations');
process.exit(0);
EOF

  write_file "$ROOT_DIR/scripts/validate/check-no-direct-datastore.mjs" <<'EOF'
// Path:    scripts/validate/check-no-direct-datastore.mjs
// Purpose: Enforce Principle 6 — no direct Firestore/Storage access outside the
//          repository layer in packages/platform-substrate.
// Owner:   PLT + SEC
// TODO(PLT): grep for forbidden imports outside the repository allowlist.
console.log('[datastore] would assert repository-only persistence');
process.exit(0);
EOF

  write_file "$ROOT_DIR/scripts/validate/check-event-schemas.mjs" <<'EOF'
// Path:    scripts/validate/check-event-schemas.mjs
// Purpose: Enforce ADR-007 — every emitted event has a registered, versioned
//          JSON Schema; payload changes follow additive/backward-compat rules.
// Owner:   PLT
// TODO(PLT): validate contracts/events/registry against emitted event names.
console.log('[events] would validate event names against the schema registry');
process.exit(0);
EOF
}

# ============================================================================
#  SECTION E — /contracts (OpenAPI, event schema registry, error catalog)
# ============================================================================
gen_contracts() {
  hdr "/contracts — API + event source of truth (R2)"

  readme "$ROOT_DIR/contracts/README.md" "Contracts (dotstrap-contracts)" \
"The single source of truth for north-south APIs and domain events.
Consumed by services, apps, and generated clients.

- \`openapi/\` — OpenAPI 3.1 specs per bounded context.
- \`events/\` — versioned event envelope + JSON Schema registry (ADR-007, Appendix E).
- \`errors/\` — Error Catalog (Appendix F).

Breaking changes require an ADR + deprecation window (Principle 12)."

  write_file "$ROOT_DIR/contracts/package.json" <<'EOF'
{
  "//": "Path: contracts/package.json — versioned contract artifacts. Owner: PLT+CORE.",
  "name": "@dotstrap/contracts",
  "version": "0.0.0",
  "private": true,
  "//todo": "TODO(PLT): add openapi lint + schema validation scripts in Phase 1."
}
EOF

  readme "$ROOT_DIR/contracts/openapi/README.md" "OpenAPI Specs" \
"One spec per bounded context. North-south only (client ↔ API Gateway ↔ services).
TODO(CORE): author specs as modules are implemented. Keep versioned under /api/v1."

  write_file "$ROOT_DIR/contracts/openapi/api.v1.yaml" <<'EOF'
# Path:    contracts/openapi/api.v1.yaml
# Purpose: Root OpenAPI 3.1 document for the public/authenticated API (v1).
# Owner:   PLT + CORE
# TODO(CORE): add paths per module. API versioning per Diagrams §9.3.
openapi: "3.1.0"
info:
  title: Dotstrap API
  version: "1.0.0"
  description: "TODO: north-south contract. Frozen architecture — additive changes only."
servers:
  - url: https://api.dotstrap.example/v1
paths: {}   # TODO(CORE): populate per bounded context
components:
  schemas: {}  # TODO: reference shared schemas
EOF

  # ---- Event envelope schema (ADR-007 §E.1) ----
  write_file "$ROOT_DIR/contracts/events/README.md" <<'EOF'
# Event Schema Registry (ADR-007)

Every domain event conforms to the versioned envelope (`envelope.schema.json`)
and carries a payload validated by a registered schema in `registry/`.

Rules:
- At-least-once delivery; consumers idempotent on `eventId`.
- Ordering key = `aggregateId`.
- Additive payload changes bump minor; breaking changes = new `eventVersion` + ADR.

See Appendix E for the catalog. TODO(PLT): add one schema file per event.
EOF

  write_file "$ROOT_DIR/contracts/events/envelope.schema.json" <<'EOF'
{
  "//path": "contracts/events/envelope.schema.json",
  "//purpose": "Canonical versioned event envelope (ADR-007 §E.1, G5/G7).",
  "//owner": "PLT",
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "$id": "https://schemas.dotstrap.example/events/envelope/1",
  "title": "DomainEventEnvelope",
  "type": "object",
  "required": ["eventId","eventName","eventVersion","occurredAt","regionId","workspaceId","aggregateId","aggregateType","producer","schemaRef","payload"],
  "properties": {
    "eventId":       { "type": "string", "description": "UUID; consumer idempotency key" },
    "eventName":     { "type": "string" },
    "eventVersion":  { "type": "integer", "minimum": 1 },
    "occurredAt":    { "type": "string", "format": "date-time" },
    "regionId":      { "type": "string", "enum": ["in","eu","us"] },
    "workspaceId":   { "type": "string" },
    "aggregateId":   { "type": "string", "description": "Pub/Sub ordering key" },
    "aggregateType": { "type": "string" },
    "traceId":       { "type": "string" },
    "producer":      { "type": "string", "description": "service@sha" },
    "schemaRef":     { "type": "string", "description": "registry://<event>/<version>" },
    "payload":       { "type": "object" }
  },
  "additionalProperties": false
}
EOF

  readme "$ROOT_DIR/contracts/events/registry/README.md" "Event Payload Registry" \
"One JSON Schema per event/version (e.g. \`workitem.created.1.schema.json\`).
Validated in CI by \`scripts/validate/check-event-schemas.mjs\`.
TODO(owning teams): add schemas as events are emitted (Appendix E catalog)."

  # Seed one example schema (structure only, from Appendix E)
  write_file "$ROOT_DIR/contracts/events/registry/workitem.created.1.schema.json" <<'EOF'
{
  "//path": "contracts/events/registry/workitem.created.1.schema.json",
  "//purpose": "PLACEHOLDER payload schema for WorkItemCreated v1 (Appendix E).",
  "//owner": "CORE (Work Item module)",
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "$id": "registry://workitem.created/1",
  "title": "WorkItemCreated.v1.payload",
  "type": "object",
  "required": ["workItemId","workspaceId"],
  "properties": {
    "workItemId": { "type": "string" },
    "workspaceId": { "type": "string" }
  },
  "//todo": "TODO(CORE): complete payload per Work Item aggregate (Phase 11).",
  "additionalProperties": true
}
EOF

  # ---- Error catalog (Appendix F) ----
  write_file "$ROOT_DIR/contracts/errors/error-catalog.json" <<'EOF'
{
  "//path": "contracts/errors/error-catalog.json",
  "//purpose": "Machine-readable Error Catalog (Appendix F). Single source of truth for error codes used across services + clients.",
  "//owner": "PLT",
  "//todo": "TODO(PLT): keep in sync with docs/architecture/appendices.md Appendix F.",
  "errors": [
    { "code": "DS-AUTH-001", "category": "Auth", "http": 401, "meaning": "Invalid/expired token" },
    { "code": "DS-AUTH-002", "category": "Auth", "http": 403, "meaning": "Insufficient permission" },
    { "code": "DS-TEN-001",  "category": "Tenancy", "http": 403, "meaning": "Cross-tenant access denied" },
    { "code": "DS-REGION-001","category": "Routing", "http": 409, "meaning": "Region mismatch" },
    { "code": "DS-AI-001",   "category": "AI", "http": 429, "meaning": "AI budget exceeded (ADR-005)" },
    { "code": "DS-AI-002",   "category": "AI", "http": 503, "meaning": "No permitted provider in region (ADR-004)" },
    { "code": "DS-AI-003",   "category": "AI", "http": 402, "meaning": "Cost breaker tripped" },
    { "code": "DS-ABUSE-001","category": "Abuse", "http": 429, "meaning": "Rate limit exceeded" },
    { "code": "DS-ABUSE-002","category": "Abuse", "http": 200, "meaning": "Bot challenge required" },
    { "code": "DS-VAL-001",  "category": "Validation", "http": 400, "meaning": "Payload failed schema" },
    { "code": "DS-EVT-001",  "category": "Events", "http": 500, "meaning": "Outbox publish failed (internal)" },
    { "code": "DS-RATE-001", "category": "Quota", "http": 429, "meaning": "Plan quota exceeded" }
  ]
}
EOF
}

# ============================================================================
#  SECTION F — /design-tokens (R3, tokens only — H2)
# ============================================================================
gen_tokens() {
  hdr "/design-tokens — Tokens Studio + Style Dictionary (R3)"

  readme "$ROOT_DIR/design-tokens/README.md" "Design Tokens (tokens only — H2)" \
"Platform-neutral design tokens generated from Figma (Tokens Studio) and compiled
with Style Dictionary into CSS/TS (web) and Dart (app). **Components are NOT
shared** — only tokens (Constitution 4.14–4.15, ADR-006, H2)."

  write_file "$ROOT_DIR/design-tokens/package.json" <<'EOF'
{
  "//": "Path: design-tokens/package.json | Owner: WEB+APP",
  "name": "@dotstrap/design-tokens",
  "version": "0.0.0",
  "private": true,
  "//todo": "TODO(WEB): add style-dictionary build in Phase 2."
}
EOF

  write_file "$ROOT_DIR/design-tokens/style-dictionary.config.json" <<'EOF'
{
  "//path": "design-tokens/style-dictionary.config.json",
  "//purpose": "Compile tokens/ into web (css/ts) + app (dart) outputs.",
  "//owner": "WEB + APP",
  "source": ["tokens/**/*.json"],
  "platforms": {
    "css": { "transformGroup": "css", "buildPath": "build/css/", "files": [{ "destination": "tokens.css", "format": "css/variables" }] },
    "ts":  { "transformGroup": "js",  "buildPath": "build/ts/",  "files": [{ "destination": "tokens.ts", "format": "javascript/es6" }] },
    "dart":{ "transformGroup": "flutter", "buildPath": "build/dart/", "files": [{ "destination": "tokens.dart", "format": "flutter/class.dart" }] }
  }
}
EOF

  readme "$ROOT_DIR/design-tokens/tokens/README.md" "Token Sources" \
"Raw token JSON exported from Tokens Studio. TODO(WEB): populate color, typography,
spacing, radius, elevation, motion, breakpoints (Constitution 5.31)."

  write_file "$ROOT_DIR/design-tokens/tokens/color.json" <<'EOF'
{ "//": "PLACEHOLDER color tokens. TODO(WEB): replace with Tokens Studio export.", "color": {} }
EOF
  readme "$ROOT_DIR/design-tokens/build/README.md" "Generated Outputs" \
"Build artifacts (gitignored). Do not edit by hand — regenerate via Style Dictionary."
}

# ============================================================================
#  SECTION G — /infra (Terraform + emulators, R1)
# ============================================================================
gen_infra() {
  hdr "/infra — Terraform + emulators (R1)"

  readme "$ROOT_DIR/infra/README.md" "Infrastructure (dotstrap-infra)" \
"Terraform for the global identity project + regional data/compute projects
(ADR-001, ADR-003). Region-by-region; residency preserved. Emulators under
\`emulators/\` for local dev.

Layout:
- \`modules/\` — reusable TF modules (run, pubsub, firestore, secrets, gateway).
- \`envs/\` — per-environment roots (global, eu, us, in).
- \`emulators/\` — Firebase/Firestore/PubSub emulator config."

  write_file "$ROOT_DIR/infra/versions.tf" <<'EOF'
# Path:    infra/versions.tf
# Purpose: Pin Terraform + provider versions (Principle 18).
# Owner:   PLT
# TODO(PLT): set exact provider versions in Phase 0.
terraform {
  required_version = ">= 1.7.0"
  required_providers {
    google = { source = "hashicorp/google", version = "~> 5.0" }
  }
}
EOF

  # Reusable modules (structure only)
  for m in run pubsub firestore secrets gateway; do
    readme "$ROOT_DIR/infra/modules/$m/README.md" "Terraform module: $m" \
"Reusable module for the '$m' resources. TODO(PLT): implement in Phase 0/1."
    write_file "$ROOT_DIR/infra/modules/$m/main.tf" <<EOF
# Path:    infra/modules/${m}/main.tf
# Purpose: Reusable '${m}' resources (ADR-001/003).
# Owner:   PLT
# TODO(PLT): implement. NO business logic — infra only.
EOF
    write_file "$ROOT_DIR/infra/modules/$m/variables.tf" <<EOF
# Path: infra/modules/${m}/variables.tf | Owner: PLT
# TODO(PLT): declare inputs (project_id, region_id, ...).
EOF
    write_file "$ROOT_DIR/infra/modules/$m/outputs.tf" <<EOF
# Path: infra/modules/${m}/outputs.tf | Owner: PLT
# TODO(PLT): declare outputs.
EOF
  done

  # Environment roots
  for e in global eu us in; do
    local role="regional data/compute project"
    [[ "$e" == "global" ]] && role="global identity anchor (Firebase Auth + membership index)"
    readme "$ROOT_DIR/infra/envs/$e/README.md" "Environment: $e" \
"Terraform root for the **$e** ${role} (ADR-001).
TODO(PLT): compose modules/. \`global\` hosts NO business PII (Appendix D)."
    write_file "$ROOT_DIR/infra/envs/$e/main.tf" <<EOF
# Path:    infra/envs/${e}/main.tf
# Purpose: Compose infra modules for the '${e}' project — ${role}.
# Owner:   PLT
# TODO(PLT): wire modules. Regional envs carry business data; global does not.
EOF
    write_file "$ROOT_DIR/infra/envs/$e/backend.tf.example" <<EOF
# Path: infra/envs/${e}/backend.tf.example | Owner: PLT
# Copy to backend.tf and configure remote state (GCS). Never commit real state.
# TODO(PLT): set bucket + prefix for '${e}'.
EOF
  done

  # Emulators
  readme "$ROOT_DIR/infra/emulators/README.md" "Local Emulators" \
"Firebase Auth + Firestore + Pub/Sub emulators for local dev (Exec Phase 0).
Started by \`scripts/dev.sh\`. TODO(PLT): finalize ports + seed data."
  write_file "$ROOT_DIR/infra/emulators/firebase.json" <<'EOF'
{
  "//path": "infra/emulators/firebase.json",
  "//purpose": "Local emulator suite config (Auth, Firestore, Pub/Sub).",
  "//owner": "PLT",
  "emulators": {
    "auth":      { "port": 9099 },
    "firestore": { "port": 8080 },
    "pubsub":    { "port": 8085 },
    "ui":        { "enabled": true }
  },
  "//todo": "TODO(PLT): reference firestore.rules + seed in Phase 1."
}
EOF
  write_file "$ROOT_DIR/infra/emulators/firestore.rules" <<'EOF'
// Path:    infra/emulators/firestore.rules
// Purpose: Defense-in-depth tenant rules (H3). NOT the primary control — the
//          tenant-scoped repository is (Principle 7).
// Owner:   SEC + PLT
rules_version = '2';
service cloud.firestore {
  match /databases/{db}/documents {
    // TODO(SEC): enforce workspaceId/regionId scoping. Default deny.
    match /{document=**} { allow read, write: if false; }
  }
}
EOF
}

# ============================================================================
#  SECTION H — /packages (platform substrate + shared libs)
# ============================================================================
gen_packages() {
  hdr "/packages — platform substrate + shared libraries"

  # Generic package emitter with standard internal structure
  emit_package() {
    local pkg="$1" title="$2" owner="$3" purpose="$4"
    local base="$ROOT_DIR/packages/$pkg"
    readme "$base/README.md" "$title" "$purpose

**Owner:** $owner

Structure: \`src/\` (implementation), \`test/\` (unit), \`docs/\` (usage)."
    write_file "$base/package.json" <<EOF
{
  "//": "Path: packages/${pkg}/package.json | Owner: ${owner}",
  "name": "@dotstrap/${pkg}",
  "version": "0.0.0",
  "private": true,
  "type": "module",
  "main": "src/index.ts",
  "//todo": "TODO(${owner}): add deps + build during Phase 1."
}
EOF
    write_file "$base/tsconfig.json" <<EOF
{
  "//": "Path: packages/${pkg}/tsconfig.json",
  "extends": "../../tsconfig.base.json",
  "compilerOptions": { "outDir": "dist", "rootDir": "src" },
  "include": ["src"]
}
EOF
    write_file "$base/src/index.ts" <<EOF
// Path:    packages/${pkg}/src/index.ts
// Purpose: Public surface of @dotstrap/${pkg}. Export only stable interfaces.
// Owner:   ${owner}
// TODO(${owner}): implement in Phase 1. No business logic here.
export {};
EOF
    readme "$base/test/README.md" "Tests: $title" "TODO(${owner}): unit tests."
    readme "$base/docs/README.md" "Docs: $title" "TODO(${owner}): usage docs (Principle 19)."
  }

  # ---- platform-substrate (the load-bearing package) ----
  emit_package "platform-substrate" "Platform Substrate" "PLT" \
"The load-bearing foundation every module inherits. Provides the tenant-scoped
repository, transactional outbox, event bus client, tenancy guard, and idempotent
consumer helpers (Principles 5/6/7; ADR-007)."

  # Extra substructure specific to platform-substrate
  local ps="$ROOT_DIR/packages/platform-substrate/src"
  readme "$ps/repository/README.md" "Tenant-Scoped Repository (Principle 6/7, H3)" \
"The ONLY place allowed to touch Firestore/Storage directly. Injects regionId +
workspaceId on every read/write. All modules persist through this layer.
TODO(PLT): implement in Phase 1."
  write_file "$ps/repository/index.ts" <<'EOF'
// Path:    packages/platform-substrate/src/repository/index.ts
// Purpose: Tenant-scoped repository interface (Principle 6/7). The only code
//          permitted to import the datastore SDK (see .eslintrc override).
// Owner:   PLT
// TODO(PLT): define Repository<T> with mandatory { regionId, workspaceId }.
export {};
EOF
  readme "$ps/outbox/README.md" "Transactional Outbox (ADR-007)" \
"Atomic business-write + outbox-event in one transaction; relay publishes to
Pub/Sub. TODO(PLT): implement writer + relay contract in Phase 1."
  write_file "$ps/outbox/index.ts" <<'EOF'
// Path:    packages/platform-substrate/src/outbox/index.ts
// Purpose: Transactional outbox writer (ADR-007). Business write + events commit
//          atomically; a relay publishes to Pub/Sub with orderingKey=aggregateId.
// Owner:   PLT
// TODO(PLT): implement in Phase 1. Consumers must be idempotent on eventId.
export {};
EOF
  readme "$ps/eventbus/README.md" "Event Bus Client (ADR-007)" \
"Publish/subscribe helpers over Pub/Sub with DLQ + idempotency. TODO(PLT)."
  write_file "$ps/eventbus/index.ts" <<'EOF'
// Path:    packages/platform-substrate/src/eventbus/index.ts
// Purpose: Region-scoped Pub/Sub client + idempotent-consumer helper (ADR-007).
// Owner:   PLT
// TODO(PLT): implement in Phase 1.
export {};
EOF
  readme "$ps/tenancy/README.md" "Tenancy Guard (H3)" \
"Extracts regionId/workspaceId from the request context and enforces them.
Backed by CI cross-tenant isolation tests. TODO(PLT)."
  write_file "$ps/tenancy/index.ts" <<'EOF'
// Path:    packages/platform-substrate/src/tenancy/index.ts
// Purpose: Tenancy context + guard (H3). Enforced, not documented.
// Owner:   PLT + SEC
// TODO(PLT): implement in Phase 1/6. Cross-tenant leak tests are a required gate.
export {};
EOF

  # ---- other shared libs ----
  emit_package "observability" "Observability Framework" "SRE" \
"Structured logs + metrics (RED + business) + distributed traces with reqId,
traceId, regionId, workspaceId (Principle 15). TODO(SRE) Phase 1."
  emit_package "logging" "Logging Framework" "PLT" \
"Structured JSON logging with correlation IDs. Wraps Cloud Logging. TODO(PLT)."
  emit_package "feature-flags" "Feature Flag Framework" "PLT" \
"Flags for staged rollout + kill-switch (Principle 14). Flags are temporary and
cleaned up after adoption. TODO(PLT) Phase 1/8."
  emit_package "contracts-client" "Generated Contracts Client" "PLT" \
"Typed clients generated from /contracts (OpenAPI + event schemas). Output under
src/generated (linguist-generated). TODO(PLT): wire codegen in Phase 1."
}

# ============================================================================
#  SECTION I — /services (core + 15 modules, ai-gateway, conversation-engine)
# ============================================================================
gen_services() {
  hdr "/services — deployables (ADR-003: exactly three)"

  # ---------- core (modular monolith) ----------
  local core="$ROOT_DIR/services/core"
  readme "$core/README.md" "dotstrap-core (Modular Monolith, R4)" \
"The single MVP deployable containing the **15 bounded modules** as enforced
internal modules (ADR-003). Modules communicate via published interfaces + events
only — never shared datastore access. \`platform/\` wires the substrate; \`modules/\`
holds the domains."
  write_file "$core/package.json" <<'EOF'
{
  "//": "Path: services/core/package.json | Owner: CORE",
  "name": "@dotstrap/core",
  "version": "0.0.0",
  "private": true,
  "type": "module",
  "//todo": "TODO(CORE): add server bootstrap (Cloud Run) in Phase 1 — NO business logic in skeleton."
}
EOF
  write_file "$core/tsconfig.json" <<'EOF'
{
  "extends": "../../tsconfig.base.json",
  "compilerOptions": { "outDir": "dist", "rootDir": "src" },
  "include": ["src", "modules"]
}
EOF
  write_file "$core/Dockerfile" <<'EOF'
# Path:    services/core/Dockerfile
# Purpose: Container image for dotstrap-core (Cloud Run). Placeholder.
# Owner:   PLT
# TODO(PLT): finalize in Phase 1. Multi-stage build; non-root; distroless base.
FROM node:20-slim AS base
WORKDIR /app
# TODO: COPY + pnpm install --prod + build
CMD ["node", "dist/main.js"]  # TODO(CORE): real entrypoint
EOF
  readme "$core/src/README.md" "core/src — composition root" \
"Wires the platform substrate + registers modules. TODO(CORE): bootstrap only."
  readme "$core/platform/README.md" "core/platform — substrate wiring" \
"Binds @dotstrap/platform-substrate (repository, outbox, eventbus, tenancy) +
observability + feature-flags into the running service. TODO(PLT)."

  # ---------- the 15 bounded modules (Appendix B/C) ----------
  # A module gets the mandated 6 layers + README each (quality rule).
  gen_module() {
    local mod="$1" desc="$2" owner="$3"
    local mbase="$core/modules/$mod"
    readme "$mbase/README.md" "Module: $mod" \
"$desc

**Owner:** $owner · **Deployable:** dotstrap-core (in-process module).

Layers (mandated for every module):
- \`domain/\` — entities, value objects, invariants (no I/O).
- \`application/\` — use cases / orchestration.
- \`infrastructure/\` — repository impls (via substrate), event handlers.
- \`interfaces/\` — published API this module exposes to others + HTTP handlers.
- \`tests/\` — unit + tenant-isolation + contract tests.
- \`documentation/\` — module docs (Principle 19).

Rules: writes only its own domain; other modules access it via \`interfaces/\`
only; persistence via the tenant-scoped repository (Principle 6); events via the
outbox (ADR-007)."
    for layer in domain application infrastructure interfaces tests documentation; do
      readme "$mbase/$layer/README.md" "$mod / $layer" \
"TODO($owner): implement the $layer layer for the $mod module. No business logic in skeleton."
      # a keep file so the layer dir is meaningful even before code
      write_file "$mbase/$layer/.gitkeep" <<EOF
# $mod/$layer — placeholder. TODO($owner): add $layer code (see module README).
EOF
    done
    # index at module interface layer
    write_file "$mbase/interfaces/index.ts" <<EOF
// Path:    services/core/modules/${mod}/interfaces/index.ts
// Purpose: Published interface of the ${mod} module. Other modules import ONLY
//          from here (ADR-003 boundary). No internals leak out.
// Owner:   ${owner}
// TODO(${owner}): export the ${mod} module's stable contract.
export {};
EOF
  }

  gen_module identity      "Global identity anchor consumption + membership resolution + claims (ADR-001)." "IDN"
  gen_module organization  "Organization lifecycle, plans, subscription linkage." "CORE"
  gen_module workspace     "Tenant boundary, settings, region pinning (H3)." "CORE"
  gen_module profile       "Public presence configuration (data owner; SSR reads via interface)." "CORE"
  gen_module skill         "Conversation capabilities + qualification rules; prompt/eval lifecycle (G4)." "CORE"
  gen_module conversation  "Authenticated conversation orchestration; intent capture." "AIE"
  gen_module workitem      "⭐ System of record. Work Item aggregate + state mapping (M4); emits events." "CORE"
  gen_module task          "Tasks within a Work Item." "CORE"
  gen_module notification  "Multi-channel notifications (event consumer; idempotent)." "CORE"
  gen_module analytics     "Aggregates + insights; BigQuery sink producer (ADR-002)." "DATA"
  gen_module search-indexer "Search read-model indexer from outbox (ADR-002, Growth)." "DATA"
  gen_module integration   "External systems via signed webhooks (Appendix H)." "CORE"
  gen_module billing       "Subscriptions, plan quotas, cost tagging (M7)." "CORE"
  gen_module audit         "Append-only security/audit trail (Principle 8)." "SEC"

  # ---------- ai-gateway (R5) ----------
  local ag="$ROOT_DIR/services/ai-gateway"
  readme "$ag/README.md" "ai-gateway (R5)" \
"Sole enforcement point for AI provider access (ADR-004). Residency-first routing:
HARD residency/policy filter BEFORE cost/latency; no cross-region content fallback.
Holds provider secrets; per-region allowlist; provenance logging; budgets + cost
circuit breaker (ADR-005). min-instances>=1 (G8)."
  write_file "$ag/package.json" <<'EOF'
{
  "//": "Path: services/ai-gateway/package.json | Owner: AIE",
  "name": "@dotstrap/ai-gateway",
  "version": "0.0.0",
  "private": true,
  "type": "module",
  "//todo": "TODO(AIE): Phase 9. Provider SDK imports allowed ONLY under src/providers/**."
}
EOF
  write_file "$ag/tsconfig.json" <<'EOF'
{ "extends": "../../tsconfig.base.json", "compilerOptions": { "outDir": "dist", "rootDir": "src" }, "include": ["src"] }
EOF
  write_file "$ag/Dockerfile" <<'EOF'
# Path: services/ai-gateway/Dockerfile | Owner: PLT
# TODO(PLT): Cloud Run image; min-instances>=1 set at deploy (G8).
FROM node:20-slim AS base
WORKDIR /app
CMD ["node","dist/main.js"]  # TODO(AIE)
EOF
  for layer in domain application infrastructure interfaces tests documentation; do
    readme "$ag/src/$layer/README.md" "ai-gateway / $layer" "TODO(AIE): $layer layer (ADR-004)."
  done
  readme "$ag/src/providers/README.md" "AI Provider Adapters (ADR-004)" \
"The ONLY location permitted to import AI provider SDKs (enforced by .eslintrc +
check-module-boundaries). Each adapter is region-gated by the allowlist. TODO(AIE)."
  write_file "$ag/src/allowlist/allowlist.schema.json" <<'EOF'
{
  "//path": "services/ai-gateway/src/allowlist/allowlist.schema.json",
  "//purpose": "Schema for the per-region provider allowlist (ADR-004).",
  "//owner": "AIE + SEC",
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "type": "array",
  "items": {
    "type": "object",
    "required": ["regionId","provider","endpointRegion","capabilities","retentionMode","enabled","version"],
    "properties": {
      "regionId": { "type": "string", "enum": ["in","eu","us"] },
      "provider": { "type": "string" },
      "endpointRegion": { "type": "string" },
      "capabilities": { "type": "array", "items": { "type": "string" } },
      "retentionMode": { "type": "string", "enum": ["zero","limited"] },
      "dpaReference": { "type": "string" },
      "enabled": { "type": "boolean" },
      "version": { "type": "integer" }
    }
  },
  "//todo": "TODO(AIE): a region with no enabled provider CANNOT serve inference."
}
EOF

  # ---------- conversation-engine (R6) ----------
  local ce="$ROOT_DIR/services/conversation-engine"
  readme "$ce/README.md" "conversation-engine (R6)" \
"Public, unauthenticated conversation surface (ADR-005). Enforces session/profile
budgets, sliding-window rate limits (IP+fingerprint+session), cost circuit breaker,
anomaly-triggered bot challenge, and the degradation ladder BEFORE any billable
inference. Calls ai-gateway for inference (never providers directly). min-instances>=1."
  write_file "$ce/package.json" <<'EOF'
{
  "//": "Path: services/conversation-engine/package.json | Owner: AIE+SEC",
  "name": "@dotstrap/conversation-engine",
  "version": "0.0.0",
  "private": true,
  "type": "module",
  "//todo": "TODO(AIE): Phase 8. Abuse controls are LAUNCH-BLOCKING (ADR-005)."
}
EOF
  write_file "$ce/tsconfig.json" <<'EOF'
{ "extends": "../../tsconfig.base.json", "compilerOptions": { "outDir": "dist", "rootDir": "src" }, "include": ["src"] }
EOF
  write_file "$ce/Dockerfile" <<'EOF'
# Path: services/conversation-engine/Dockerfile | Owner: PLT
# TODO(PLT): Cloud Run image; min-instances>=1 (G8).
FROM node:20-slim AS base
WORKDIR /app
CMD ["node","dist/main.js"]  # TODO(AIE)
EOF
  for layer in domain application infrastructure interfaces tests documentation; do
    readme "$ce/src/$layer/README.md" "conversation-engine / $layer" "TODO(AIE): $layer layer (ADR-005)."
  done
  readme "$ce/src/abuse/README.md" "Abuse & Cost Controls (ADR-005, launch-blocking)" \
"Budgets, rate limits, circuit breaker, bot challenge, degradation ladder. Must be
verified under load before any public inference. TODO(AIE+SEC)."
}

# ============================================================================
#  SECTION J — /apps (web Next.js, app Flutter)
# ============================================================================
gen_apps() {
  hdr "/apps — web (Next.js) + app (Flutter)"

  # ---- web (Next.js) ----
  local web="$ROOT_DIR/apps/web"
  readme "$web/README.md" "apps/web — Marketing + Public Profile (R7, ADR-006)" \
"Next.js app. Server-renders the public Profile page (\`/[username]\`) for SEO,
first-paint, and accessibility (Lighthouse >=95, WCAG AA — Appendix I). Consumes
the same API contracts + design tokens as the Flutter app. Components are NOT
shared with Flutter (H2)."
  write_file "$web/package.json" <<'EOF'
{
  "//": "Path: apps/web/package.json | Owner: WEB",
  "name": "@dotstrap/web",
  "version": "0.0.0",
  "private": true,
  "//todo": "TODO(WEB): add Next.js 15 + React + Tailwind + shadcn in Phase 2. NO screens in skeleton."
}
EOF
  write_file "$web/tsconfig.json" <<'EOF'
{ "extends": "../../tsconfig.base.json", "compilerOptions": { "jsx": "preserve", "module": "esnext", "moduleResolution": "bundler" } }
EOF
  readme "$web/app/README.md" "web/app — routes" \
"TODO(WEB): marketing routes + \`[username]\` Profile SSR (ADR-006). No screen
implementation in the skeleton."
  readme "$web/app/[username]/README.md" "Public Profile route (SSR)" \
"Server-rendered profile with JSON-LD, semantic HTML, OpenGraph, canonical URLs.
Embeds the conversation widget calling conversation-engine (ADR-005). TODO(WEB)."

  # ---- app (Flutter) ----
  local app="$ROOT_DIR/apps/app"
  readme "$app/README.md" "apps/app — Authenticated Flutter App (R8, ADR-006)" \
"Flutter app (HTML renderer default; WCAG AA is a tested gate — 13.25). Riverpod +
go_router. Feature-first structure. Consumes shared tokens + API contracts.
NO screens implemented in the skeleton."
  write_file "$app/pubspec.yaml" <<'EOF'
# Path:    apps/app/pubspec.yaml
# Purpose: Flutter package manifest (skeleton). Owner: APP
# TODO(APP): add flutter_riverpod, go_router, dio in Phase 2. No screens yet.
name: dotstrap_app
description: Dotstrap authenticated application (skeleton).
publish_to: "none"
version: 0.0.0
environment:
  sdk: ">=3.4.0 <4.0.0"
  flutter: ">=3.22.0"
# dependencies: TODO(APP)
EOF
  readme "$app/lib/README.md" "app/lib — source root" \
"Structure: \`core/\` (di, config, network), \`features/\` (feature-first — inbox,
profile-preview, settings…), \`routing/\` (go_router), \`theme/\` (from tokens).
TODO(APP)."
  for d in core features routing theme; do
    readme "$app/lib/$d/README.md" "app/lib/$d" "TODO(APP): $d layer. No business logic in skeleton."
    write_file "$app/lib/$d/.gitkeep" <<EOF
// $d placeholder. TODO(APP).
EOF
  done
  readme "$app/test/README.md" "app/test" "TODO(QA/APP): widget + a11y tests (WCAG AA gate, 13.25)."
}

# ============================================================================
#  SECTION K — /config (environment configuration)
# ============================================================================
gen_config() {
  hdr "/config — environment configuration"
  readme "$ROOT_DIR/config/README.md" "Configuration" \
"Non-secret, environment-scoped configuration. Real secrets live in Secret Manager
(M5). Global vs regional split mirrors ADR-001. \`env/*.example\` are templates."
  for env in local dev stage prod; do
    write_file "$ROOT_DIR/config/env/$env.example.json" <<EOF
{
  "//path": "config/env/${env}.example.json",
  "//purpose": "Non-secret config template for '${env}'. Copy + fill; secrets stay in Secret Manager.",
  "//owner": "PLT + SEC",
  "environment": "${env}",
  "regions": ["eu"],
  "globalProject": "dotstrap-${env}-global",
  "//todo": "TODO(PLT): expand per environment. Add regions [in,us] as they onboard."
}
EOF
  done
}

# ============================================================================
#  SECTION L — /docs templates (runbooks, releases, security, docs)
# ============================================================================
gen_doc_templates() {
  hdr "/docs/templates — runbook, release, security, doc templates"

  readme "$ROOT_DIR/docs/templates/README.md" "Documentation Templates" \
"Reusable templates. Copy when creating a new runbook/release/ADR/module doc."

  write_file "$ROOT_DIR/docs/templates/runbooks/RUNBOOK_TEMPLATE.md" <<'EOF'
# Runbook: <Service / Scenario>
<!-- Owner: SRE | Structure per Appendix J.5. Tier-1/Tier-2 services REQUIRE one. -->
## Summary
## Symptoms
## Dashboards
<!-- Link Cloud Monitoring dashboards -->
## Diagnosis steps
## Mitigations
## Escalation
## Rollback
## Related
- SLOs: <link>  · Error Catalog: Appendix F  · Failure Matrix: Diagrams §8.1
EOF

  write_file "$ROOT_DIR/docs/templates/releases/RELEASE_TEMPLATE.md" <<'EOF'
# Release: <deployable> <version> — <region>
<!-- Owner: SRE | Staged GA per Exec §19. Deployables: core|ai-gateway|conversation-engine -->
## Scope / changes
## Pre-flight (must be green)
- [ ] CI green (arch guardrails, tests, contracts)
- [ ] Production Readiness Checklist items relevant to this change (Exec §20)
- [ ] Region has >=1 permitted AI provider (ADR-004) — if AI-affecting
- [ ] Feature flags + rollback verified
## Rollout
- [ ] Canary in region
- [ ] Promote on healthy SLOs; freeze on error-budget breach (G3)
## Rollback plan
## Post-release monitoring
EOF

  write_file "$ROOT_DIR/docs/templates/security/THREAT_MODEL_TEMPLATE.md" <<'EOF'
# Threat Model: <feature/surface>
<!-- Owner: SEC | STRIDE per Diagrams §7. Part of Phase 17 + per-feature DoD. -->
## Assets & data classification (Appendix D)
## Trust boundaries (Diagrams §7.2)
## STRIDE analysis
| Threat | Vector | Mitigation | Status |
|---|---|---|---|
## Residency considerations (ADR-004)
## Abuse considerations (ADR-005, if public)
## Open risks -> Risk Register (Exec §17)
EOF

  write_file "$ROOT_DIR/docs/templates/security/SECURITY_CHECKLIST.md" <<'EOF'
# Feature Security Checklist (Definition of Done — Diagrams §7.3)
- [ ] Input validated at boundary; output sanitized.
- [ ] Every query via the tenant-scoped repository (H3).
- [ ] AuthZ enforced server-side; sensitive ops re-verified (M2).
- [ ] No secret in code/config; Secret Manager + 90-day rotation (M5).
- [ ] PII classified + residency-pinned (Appendix D).
- [ ] Events via outbox with versioned schema (ADR-007).
- [ ] Abuse controls applied if public (ADR-005).
- [ ] Audit record for security-sensitive actions.
- [ ] Cross-tenant isolation test added to CI (H3).
EOF

  write_file "$ROOT_DIR/docs/templates/docs/ADR_TEMPLATE.md" <<'EOF'
# ADR-XXX — <Title>
<!-- The architecture is FROZEN. New ADRs require Governance Board approval and
     must SUPERSEDE, never silently edit, an existing decision (Principle 12). -->
- Status: Proposed
- Date: <YYYY-MM-DD>
- Deciders: <names>
- Related: <ADRs>
## Purpose
## Context
## Problem Statement
## Decision
## Alternatives Considered
## Trade-offs
## Consequences
## Migration Strategy
## Implementation Notes
## Future Evolution
## Affected Chapters
EOF

  write_file "$ROOT_DIR/docs/templates/docs/MODULE_DOC_TEMPLATE.md" <<'EOF'
# Module: <name>
<!-- Owner: <team> | Every module ships docs (Principle 19). -->
## Responsibility (single domain — Appendix C)
## Published interface (what other modules may call)
## Owned data (collections; residency — Appendix D)
## Events emitted / consumed (Appendix E)
## Invariants
## Testing (unit + tenant isolation + contract)
EOF

  # Runbook + release + security folder READMEs
  readme "$ROOT_DIR/docs/templates/runbooks/README.md" "Runbook Templates" "Copy RUNBOOK_TEMPLATE.md per Tier-1/Tier-2 service."
  readme "$ROOT_DIR/docs/templates/releases/README.md" "Release Templates" "Copy RELEASE_TEMPLATE.md per release."
  readme "$ROOT_DIR/docs/templates/security/README.md" "Security Templates" "Threat model + security checklist templates."
  readme "$ROOT_DIR/docs/templates/docs/README.md" "Doc Templates" "ADR + module documentation templates."
}

# ============================================================================
#  SECTION M — git init + hooks (guarded)
# ============================================================================
gen_git() {
  [[ $DO_GIT -eq 0 ]] && { info "skipping git (--no-git)"; return 0; }
  hdr "git — init + hooks (guarded)"
  if [[ $DRY_RUN -eq 1 ]]; then log "[dry-run] git init + hooks"; return 0; fi
  if ! command -v git >/dev/null 2>&1; then warn "git not found; skipping"; return 0; fi
  if [[ ! -d "$ROOT_DIR/.git" ]]; then
    git -C "$ROOT_DIR" init -q && ok "git initialized"
  else
    log "git repo already present"
  fi
  # commit-msg hook -> commitlint (placeholder, non-destructive)
  local hook="$ROOT_DIR/.git/hooks/commit-msg"
  if [[ ! -f "$hook" ]]; then
    cat > "$hook" <<'EOF'
#!/usr/bin/env bash
# Dotstrap commit-msg hook — enforce Conventional Commits (commitlint.config.cjs).
# TODO(PLT): call commitlint once installed. Placeholder passes through.
exit 0
EOF
    chmod +x "$hook" && ok "installed commit-msg hook (placeholder)"
  fi
  # pre-commit hook -> lint + arch guardrails (placeholder)
  local pre="$ROOT_DIR/.git/hooks/pre-commit"
  if [[ ! -f "$pre" ]]; then
    cat > "$pre" <<'EOF'
#!/usr/bin/env bash
# Dotstrap pre-commit — run architecture guardrails before commit.
# TODO(PLT): enable `node ./scripts/validate/index.mjs` once Node deps installed.
exit 0
EOF
    chmod +x "$pre" && ok "installed pre-commit hook (placeholder)"
  fi
}

# ----------------------------------------------------------------------------
#  MAIN
# ----------------------------------------------------------------------------
main() {
  hdr "Dotstrap Workspace Generator v${SCRIPT_VERSION}"
  info "root: $ROOT_DIR"
  [[ $DRY_RUN -eq 1 ]] && warn "DRY RUN — no files will be written"
  [[ $FORCE  -eq 1 ]] && warn "FORCE — existing files may be overwritten (with prompt)"

  check_prereqs
  gen_root
  gen_github
  gen_scripts
  gen_validators
  gen_contracts
  gen_tokens
  gen_infra
  gen_packages
  gen_services
  gen_apps
  gen_config
  gen_doc_templates
  gen_git

  # make generated shell scripts executable
  if [[ $DRY_RUN -eq 0 ]]; then
    chmod +x "$ROOT_DIR"/scripts/*.sh 2>/dev/null || true
  fi

  hdr "Done"
  ok    "created:     $FILES_CREATED file(s)"
  log   "skipped:     $FILES_SKIPPED file(s) (already existed)"
  [[ $FILES_OVERWRITTEN -gt 0 ]] && warn "overwritten: $FILES_OVERWRITTEN file(s)"
  ok    "new dirs:    $DIRS_CREATED"
  echo
  info "Next steps:"
  echo "  1. ./scripts/doctor.sh      # verify prerequisites"
  echo "  2. ./scripts/bootstrap.sh   # install deps + hooks"
  echo "  3. ./scripts/dev.sh         # start local emulators"
  echo
  warn "Architecture is FROZEN. Implement within docs/architecture + docs/execution only."
}

main "$@"
