$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: Entrega: anulados fuera y la pantalla se queda
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
foreach ($r in @("lib\features\tickets\presentation\pages\bandeja_entregas_page.dart", "lib\features\tickets\presentation\pages\bandeja_recepcion_bodega_page.dart", "lib\features\tickets\presentation\pages\formulario_entrega_page.dart")) {
  Copy-Item (Join-Path $PSScriptRoot "$r.respaldo") (Join-Path $raiz $r) -Force
}
foreach ($r in @("lib\features\tickets\domain\services\bandejas_proceso_service.dart", "test\features\tickets\entrega_se_queda_test.dart")) {
  $n = Join-Path $raiz $r; if (Test-Path $n) { Remove-Item $n -Force }
}
Write-Host "Restauracion completa: entrega" -ForegroundColor Green
