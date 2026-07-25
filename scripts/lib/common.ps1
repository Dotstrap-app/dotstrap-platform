# Path:    scripts/lib/common.ps1
# Purpose: Shared helpers for all *.ps1 scripts.
# Owner:   PLT
$ErrorActionPreference = 'Stop'
function Write-Ok($m){ Write-Host "✔ $m" -ForegroundColor Green }
function Write-WarnMsg($m){ Write-Host "⚠ $m" -ForegroundColor Yellow }
function Write-ErrMsg($m){ Write-Host "✗ $m" -ForegroundColor Red }
function Write-Info($m){ Write-Host "ℹ $m" -ForegroundColor Cyan }
function Test-Tool($n){ if(-not (Get-Command $n -ErrorAction SilentlyContinue)){ Write-WarnMsg "missing: $n"; return $false }; return $true }
