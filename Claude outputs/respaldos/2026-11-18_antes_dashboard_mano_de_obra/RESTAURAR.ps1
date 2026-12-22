$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: dashboard_mano_de_obra
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "dashboard_state.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\bloc\dashboard_state.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "dashboard_bloc.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\bloc\dashboard_bloc.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "dashboard_tickets_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\dashboard_tickets_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "GenerarCotizacionPage.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\GenerarCotizacionPage.dart") -Force
$n = Join-Path $raiz "lib\features\tickets\domain\constant\tarifa_mano_obra.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\domain\entities\horas_hombre_dashboard_entity.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\domain\services\horas_hombre_dashboard_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\domain\services\permisos_costos_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\presentation\widgets\seccion_mano_de_obra_widget.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\horas_hombre_dashboard_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\permisos_costos_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\seccion_mano_de_obra_widget_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: dashboard_mano_de_obra" -ForegroundColor Green
