# Path:    scripts/lint.ps1
# Purpose: Lint + format + run architecture guardrail validators.
# Owner:   PLT
# Notes:   Idempotent. Windows twin of lint.sh.
. "$PSScriptRoot/lib/common.ps1"
Write-Info "[lint] host=windows"
node ./scripts/validate/index.mjs; if($LASTEXITCODE -ne 0){ Write-ErrMsg "architecture validation failed"; exit 1 }
Write-Ok "lint complete"
