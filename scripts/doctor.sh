#!/usr/bin/env bash
# Path:    scripts/doctor.sh
# Purpose: Validate prerequisites + environment health.
# Owner:   PLT
# Notes:   Idempotent. OS-aware via scripts/lib/common.sh. Placeholder body —
#          fill in during the referenced execution phase.
source "$(dirname "$0")/lib/common.sh"
OS="$(os_detect)"
c_info "[doctor] host=${OS}"
fail=0
for t in git node; do need "$t" || fail=1; done
for t in pnpm flutter terraform gcloud firebase docker jq; do command -v "$t" >/dev/null 2>&1 && c_ok "$t" || c_warn "$t missing (needed later)"; done
[ "$fail" -eq 0 ] && c_ok "doctor OK" || { c_err "missing required tools"; exit 1; }
