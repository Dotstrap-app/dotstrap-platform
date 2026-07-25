# Path:    scripts/bootstrap.ps1
# Purpose: First-time, idempotent workspace setup (calls doctor, setup, hooks).
# Owner:   PLT
# Notes:   Idempotent. Windows twin of bootstrap.sh.
. "$PSScriptRoot/lib/common.ps1"
Write-Info "[bootstrap] host=windows"
Write-Info "running doctor…"; & "$PSScriptRoot/doctor.ps1"
Write-Info "running setup…";  & "$PSScriptRoot/setup.ps1"
# TODO(PLT): configure git hooks
Write-Ok "bootstrap complete"
