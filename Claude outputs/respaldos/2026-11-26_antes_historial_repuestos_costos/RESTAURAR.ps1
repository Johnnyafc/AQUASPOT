# Restaura el Historial a como estaba antes del cambio (repuestos solicitados / sin costos).
# Ejecutar desde la raiz del repo.
$base = "Claude outputs/respaldos/2026-11-26_antes_historial_repuestos_costos"
$files = @(
  "lib/features/tickets/presentation/pages/historial_tickets_page.dart",
  "lib/features/tickets/presentation/pages/detalle_ticket_page.dart"
)
foreach ($f in $files) { Copy-Item (Join-Path $base "$f.respaldo") $f -Force }
# Archivos nuevos del cambio:
Remove-Item -ErrorAction SilentlyContinue "lib/features/tickets/domain/services/historial_ticket_service.dart"
Remove-Item -ErrorAction SilentlyContinue "lib/features/tickets/presentation/widgets/repuestos_solicitados_historial_widget.dart"
Remove-Item -ErrorAction SilentlyContinue "test/historial_ticket_test.dart"
Write-Host "Restaurado."
