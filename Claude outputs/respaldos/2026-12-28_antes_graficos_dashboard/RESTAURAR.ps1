$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: graficos_dashboard
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
foreach ($r in @("pages\dashboard_tickets_page.dart", "bloc\dashboard_bloc.dart", "bloc\dashboard_state.dart")) {
  $ruta = "lib\features\tickets\presentation\$r"
  Copy-Item (Join-Path $PSScriptRoot "$ruta.respaldo") (Join-Path $raiz $ruta) -Force
}
foreach ($r in @("lib\features\tickets\domain\services\analisis_tiempos_dashboard_service.dart", "lib\features\tickets\presentation\widgets\dias_por_etapa_widget.dart", "lib\features\tickets\presentation\widgets\linea_mensual_widget.dart", "test\analisis_tiempos_dashboard_test.dart")) {
  $n = Join-Path $raiz $r; if (Test-Path $n) { Remove-Item $n -Force }
}
Write-Host "Restauracion completa: graficos_dashboard" -ForegroundColor Green
