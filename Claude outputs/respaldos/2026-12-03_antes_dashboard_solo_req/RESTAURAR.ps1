$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: dashboard_solo_req
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "dashboard_bloc.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\bloc\dashboard_bloc.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "dashboard_tickets_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\dashboard_tickets_page.dart") -Force
Write-Host "Restauración completa: dashboard_solo_req" -ForegroundColor Green
