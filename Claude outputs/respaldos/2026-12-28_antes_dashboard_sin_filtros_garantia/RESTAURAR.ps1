$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: dashboard_sin_filtros_garantia
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "dashboard_tickets_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\dashboard_tickets_page.dart") -Force
Write-Host "Restauración completa: dashboard_sin_filtros_garantia" -ForegroundColor Green
