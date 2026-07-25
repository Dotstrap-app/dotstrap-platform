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
