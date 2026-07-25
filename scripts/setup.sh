#!/usr/bin/env bash
# Path:    scripts/setup.sh
# Purpose: Install/refresh dependencies where appropriate (pnpm, flutter pub).
# Owner:   PLT
# Notes:   Idempotent. OS-aware via scripts/lib/common.sh. Placeholder body —
#          fill in during the referenced execution phase.
source "$(dirname "$0")/lib/common.sh"
OS="$(os_detect)"
c_info "[setup] host=${OS}"
if command -v pnpm >/dev/null 2>&1; then c_info "pnpm install (TODO: enable when packages have deps)"; else c_warn "pnpm not found"; fi
# TODO(APP): (cd apps/app && flutter pub get) when pubspec has deps
c_ok "setup done"
