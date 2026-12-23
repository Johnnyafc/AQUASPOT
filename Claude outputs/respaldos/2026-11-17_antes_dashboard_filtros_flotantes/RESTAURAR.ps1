$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: dashboard_filtros_flotantes
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "filtro_dashboard_entity.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\entities\filtro_dashboard_entity.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "dashboard_tickets_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\dashboard_tickets_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "filtro_dashboard_service_test.dart.respaldo") (Join-Path $raiz "test\features\tickets\filtro_dashboard_service_test.dart") -Force
$n = Join-Path $raiz "lib\features\tickets\presentation\widgets\filtros_flotantes_widget.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\filtros_flotantes_widget_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: dashboard_filtros_flotantes" -ForegroundColor Green
