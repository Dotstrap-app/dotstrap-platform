#!/usr/bin/env bash
# Path:    scripts/bootstrap.sh
# Purpose: First-time, idempotent workspace setup (calls doctor, setup, hooks).
# Owner:   PLT
# Notes:   Idempotent. OS-aware via scripts/lib/common.sh. Placeholder body —
#          fill in during the referenced execution phase.
source "$(dirname "$0")/lib/common.sh"
OS="$(os_detect)"
c_info "[bootstrap] host=${OS}"
need git || true
c_info "running doctor…"; "$(dirname "$0")/doctor.sh" || c_warn "doctor reported issues"
c_info "running setup…";  "$(dirname "$0")/setup.sh"  || c_warn "setup incomplete"
# TODO(PLT): configure git hooks (commit-msg -> commitlint, pre-commit -> lint)
c_ok "bootstrap complete"
