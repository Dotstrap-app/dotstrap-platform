# Path:    scripts/dev.ps1
# Purpose: Start local emulators (Firestore, Pub/Sub, Auth) + watchers.
# Owner:   PLT
# Notes:   Idempotent. Windows twin of dev.sh.
. "$PSScriptRoot/lib/common.ps1"
Write-Info "[dev] host=windows"
if(Test-Tool firebase){ Write-Info "TODO: firebase emulators:start" } else { Write-WarnMsg "firebase CLI missing" }
Write-Ok "dev environment (placeholder) ready"
