#!/usr/bin/env bash
# Path:    scripts/dev.sh
# Purpose: Start local emulators (Firestore, Pub/Sub, Auth) + watchers.
# Owner:   PLT
# Notes:   Idempotent. OS-aware via scripts/lib/common.sh. Placeholder body —
#          fill in during the referenced execution phase.
source "$(dirname "$0")/lib/common.sh"
OS="$(os_detect)"
c_info "[dev] host=${OS}"
command -v firebase >/dev/null 2>&1 && c_info "TODO: firebase emulators:start --config infra/emulators/firebase.json" || c_warn "firebase CLI missing"
# TODO(PLT): start pnpm watchers for core/ai-gateway/conversation-engine
c_ok "dev environment (placeholder) ready"
