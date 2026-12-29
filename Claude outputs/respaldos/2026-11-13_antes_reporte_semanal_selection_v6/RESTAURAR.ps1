$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: reporte_semanal_selection_v6
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "reporte_semanal_page.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\pages\reporte_semanal_page.dart") -Force
Write-Host "Restauración completa: reporte_semanal_selection_v6" -ForegroundColor Green
