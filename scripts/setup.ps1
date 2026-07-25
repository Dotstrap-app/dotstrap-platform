# Path:    scripts/setup.ps1
# Purpose: Install/refresh dependencies where appropriate (pnpm, flutter pub).
# Owner:   PLT
# Notes:   Idempotent. Windows twin of setup.sh.
. "$PSScriptRoot/lib/common.ps1"
Write-Info "[setup] host=windows"
if(Test-Tool pnpm){ Write-Info "pnpm install (TODO)" } else { Write-WarnMsg "pnpm not found" }
Write-Ok "setup done"
