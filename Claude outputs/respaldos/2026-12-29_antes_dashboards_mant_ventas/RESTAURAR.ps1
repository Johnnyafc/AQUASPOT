$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: dashboards_mant_ventas
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
foreach ($r in @("dashboard_tickets_page.dart", "historial_tickets_page.dart")) {
  $ruta = "lib\features\tickets\presentation\pages\$r"
  Copy-Item (Join-Path $PSScriptRoot "$ruta.respaldo") (Join-Path $raiz $ruta) -Force
}
foreach ($r in @(
  "lib\features\tickets\domain\services\periodo_dashboard_service.dart",
  "lib\features\tickets\domain\services\dashboard_mantenimiento_service.dart",
  "lib\features\tickets\domain\services\dashboard_ventas_service.dart",
  "lib\features\tickets\presentation\bloc\dashboard_mantenimiento_cubit.dart",
  "lib\features\tickets\presentation\bloc\dashboard_ventas_cubit.dart",
  "lib\features\tickets\presentation\pages\dashboards_page.dart",
  "lib\features\tickets\presentation\pages\dashboard_mantenimiento_page.dart",
  "lib\features\tickets\presentation\pages\dashboard_ventas_page.dart",
  "lib\features\tickets\presentation\widgets\dashboard_comun_widgets.dart",
  "test\features\tickets\dashboard_mantenimiento_service_test.dart",
  "test\features\tickets\dashboard_ventas_service_test.dart",
  "test\features\tickets\dashboards_page_test.dart"
)) {
  $n = Join-Path $raiz $r; if (Test-Path $n) { Remove-Item $n -Force }
}
Write-Host "Restauracion completa: dashboards_mant_ventas" -ForegroundColor Green
