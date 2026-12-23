$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: dashboard_filtros_casillas
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "dashboard_tickets_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\dashboard_tickets_page.dart") -Force
$n = Join-Path $raiz "lib\features\tickets\domain\entities\filtro_dashboard_entity.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\domain\services\filtro_dashboard_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\presentation\bloc\filtro_dashboard_cubit.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\presentation\widgets\filtro_multiseleccion_widget.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\filtro_dashboard_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\filtro_dashboard_cubit_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\filtro_multiseleccion_widget_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: dashboard_filtros_casillas" -ForegroundColor Green
