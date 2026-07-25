# Path:    scripts/doctor.ps1
# Purpose: Validate prerequisites + environment health.
# Owner:   PLT
# Notes:   Idempotent. Windows twin of doctor.sh.
. "$PSScriptRoot/lib/common.ps1"
Write-Info "[doctor] host=windows"
$fail=0
foreach($t in @("git","node")){ if(-not (Test-Tool $t)){ $fail=1 } else { Write-Ok $t } }
foreach($t in @("pnpm","flutter","terraform","gcloud","firebase","docker","jq")){ Test-Tool $t | Out-Null }
if($fail -eq 0){ Write-Ok "doctor OK" } else { Write-ErrMsg "missing required tools"; exit 1 }
