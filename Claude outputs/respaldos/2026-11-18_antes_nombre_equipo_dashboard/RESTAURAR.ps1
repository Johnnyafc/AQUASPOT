$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: nombre_equipo_dashboard
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "dashboard_bloc.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\bloc\dashboard_bloc.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "dashboard_tickets_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\dashboard_tickets_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "horas_hombre_dashboard_service_test.dart.respaldo") (Join-Path $raiz "test\features\tickets\horas_hombre_dashboard_service_test.dart") -Force
$n = Join-Path $raiz "lib\features\tickets\domain\services\nombre_equipo_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\nombre_equipo_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: nombre_equipo_dashboard" -ForegroundColor Green
