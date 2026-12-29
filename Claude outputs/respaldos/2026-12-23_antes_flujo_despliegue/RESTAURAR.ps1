$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: flujo_despliegue
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "CLAUDE.md.respaldo") (Join-Path $raiz "CLAUDE.md") -Force
$n = Join-Path $raiz ".github\workflows\desplegar.yml"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: flujo_despliegue" -ForegroundColor Green
