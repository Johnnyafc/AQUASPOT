$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: en_proceso_dashboard
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "lib\features\tickets\presentation\pages\dashboard_tickets_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\dashboard_tickets_page.dart") -Force
Write-Host "Restauracion completa: en_proceso_dashboard" -ForegroundColor Green
