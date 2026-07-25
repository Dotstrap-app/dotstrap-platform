#!/usr/bin/env bash
# Path:    scripts/release.sh
# Purpose: Staged, per-deployable, per-region release (Exec §19).
# Owner:   PLT
# Notes:   Idempotent. OS-aware via scripts/lib/common.sh. Placeholder body —
#          fill in during the referenced execution phase.
source "$(dirname "$0")/lib/common.sh"
OS="$(os_detect)"
c_info "[release] host=${OS}"
# TODO(SRE): implement staged GA (eu -> us -> in). Each region requires >=1
#            permitted AI provider (ADR-004). Flag-gated + rollbackable.
c_warn "release is a guarded placeholder — see docs/templates/releases"
