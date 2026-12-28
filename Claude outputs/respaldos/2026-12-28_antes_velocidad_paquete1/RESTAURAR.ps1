$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: velocidad_paquete1
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
foreach ($r in @("lib\features\tickets\presentation\pages\evaluacion_tecnica_page.dart", "lib\features\tickets\presentation\pages\despacho_ticket_bodega_page.dart", "lib\features\tickets\presentation\pages\subir_evidencia_trabajo_page.dart", "lib\features\tickets\presentation\pages\creacion_ticket_page.dart", "lib\features\tickets\presentation\pages\evaluacion_mantenimiento_page.dart", "lib\features\tickets\presentation\widgets\evidencia_retiro_widget.dart", "lib\features\tickets\presentation\widgets\mantenimiento_interno_form_widget.dart", "lib\features\maquinaria\presentation\widgets\selector_archivo_widget.dart", "lib\features\tickets\presentation\widgets\camera_manager_widget.dart", "lib\injection_container.dart", "web\index.html", "lib\core\network\network_info.dart")) {
  Copy-Item (Join-Path $PSScriptRoot "$r.respaldo") (Join-Path $raiz $r) -Force
}
foreach ($r in @("lib\core\utils\limites_foto.dart", "lib\core\network\red_dispositivo.dart", "lib\core\network\red_dispositivo_stub.dart", "lib\core\network\red_dispositivo_web.dart", "test\core\network_info_test.dart")) {
  $n = Join-Path $raiz $r; if (Test-Path $n) { Remove-Item $n -Force }
}
Write-Host "Restauracion completa: velocidad_paquete1" -ForegroundColor Green
