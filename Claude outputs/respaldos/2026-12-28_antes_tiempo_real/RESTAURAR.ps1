$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: tiempo_real
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
foreach ($r in @(
  "lib\features\tickets\data\datasources\ticket_remote_datasource.dart",
  "lib\features\tickets\data\datasources\ticket_remote_datasource_impl.dart",
  "lib\core\services\emulador_firebase.dart",
  "lib\features\tickets\data\repositories\ticket_repository_impl.dart",
  "lib\features\tickets\domain\repositories\ticket_repository.dart",
  "lib\injection_container.dart",
  "lib\features\tickets\presentation\bloc\ticket_event.dart",
  "lib\features\tickets\presentation\bloc\ticket_state.dart",
  "lib\features\tickets\presentation\bloc\ticket_bloc.dart",
  "lib\features\tickets\presentation\pages\bandeja_despacho_bodega_page.dart",
  "lib\features\tickets\presentation\pages\evaluacion_venta_repuesto_page.dart",
  "lib\features\tickets\presentation\pages\evaluacion_tecnica_page.dart",
  "lib\features\tickets\presentation\pages\despacho_ticket_bodega_page.dart",
  "lib\features\tickets\presentation\pages\GenerarCotizacionPage.dart",
  "lib\features\tickets\presentation\pages\validacion_bodega_compras_page.dart",
  "lib\features\tickets\presentation\pages\supervisor_excepcion_compras_page.dart",
  "lib\features\tickets\presentation\pages\subir_evidencia_trabajo_page.dart",
  "lib\features\tickets\presentation\pages\materiales_recibidos_taller_page.dart",
  "lib\features\tickets\presentation\pages\recepcion_repuestos_tecnico_page.dart",
  "lib\features\tickets\presentation\pages\validacion_simple_despacho_page.dart",
  "lib\features\tickets\presentation\pages\GestionComprasPage.dart",
  "lib\features\tickets\presentation\pages\BandejaProformasEnviadasPage.dart",
  "lib\features\tickets\presentation\pages\DetalleValidacionFacturacionPage.dart",
  "lib\features\tickets\presentation\pages\cotizacion_venta_repuesto_page.dart",
  "lib\features\tickets\presentation\pages\RevisionGarantiaPage.dart",
  "lib\features\tickets\presentation\pages\detalle_proforma_page.dart",
  "lib\features\tickets\presentation\pages\materiales_despachados_taller_page.dart",
  "lib\features\tickets\presentation\pages\revision_evaluacion_tecnica_page.dart",
  "lib\features\tickets\presentation\pages\BandejaTrabajosPage.dart",
  "lib\features\tickets\presentation\pages\creacion_codigos_venta_page.dart",
  "lib\features\tickets\presentation\pages\modificar_ticket_page.dart",
  "lib\features\tickets\presentation\pages\formulario_entrega_page.dart",
  "lib\features\tickets\presentation\pages\estacion_bodega_page.dart",
  "lib\features\tickets\presentation\pages\AsignacionCostosPage.dart",
  "lib\features\tickets\presentation\pages\historial_tickets_page.dart",
  "lib\features\tickets\presentation\pages\bandeja_evaluaciones_page.dart",
  "lib\features\tickets\presentation\pages\bandeja_revisiones_garantias_page.dart",
  "lib\features\tickets\presentation\pages\bandeja_fallas_pendientes_page.dart",
  "lib\features\auth\presentation\pages\main_menu_page.dart",
  "lib\features\tickets\presentation\pages\bandeja_recepcion_bodega_page.dart"
)) {
  Copy-Item (Join-Path $PSScriptRoot "$r.respaldo") (Join-Path $raiz $r) -Force
}
foreach ($r in @(
  "lib\features\tickets\data\datasources\lista_tickets_en_vivo.dart",
  "lib\features\tickets\domain\usecases\escuchar_tickets_usecase.dart",
  "test\features\tickets\tiempo_real_tickets_test.dart"
)) {
  $n = Join-Path $raiz $r; if (Test-Path $n) { Remove-Item $n -Force }
}
Write-Host "Restauracion completa: tiempo_real" -ForegroundColor Green
