#!/usr/bin/env bash
# Path:    scripts/lint.sh
# Purpose: Lint + format + run architecture guardrail validators.
# Owner:   PLT
# Notes:   Idempotent. OS-aware via scripts/lib/common.sh. Placeholder body —
#          fill in during the referenced execution phase.
source "$(dirname "$0")/lib/common.sh"
OS="$(os_detect)"
c_info "[lint] host=${OS}"
# TODO(PLT): eslint + prettier + dart format in Phase 1
node ./scripts/validate/index.mjs || { c_err "architecture validation failed"; exit 1; }
c_ok "lint complete"
