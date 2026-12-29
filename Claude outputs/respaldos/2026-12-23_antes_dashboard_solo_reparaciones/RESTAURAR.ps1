$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: dashboard_solo_reparaciones
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "dashboard_bloc.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\bloc\dashboard_bloc.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "dashboard_tickets_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\dashboard_tickets_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "historial_tickets_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\historial_tickets_page.dart") -Force
$n = Join-Path $raiz "lib\features\tickets\domain\services\alcance_dashboard_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\alcance_dashboard_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: dashboard_solo_reparaciones" -ForegroundColor Green
