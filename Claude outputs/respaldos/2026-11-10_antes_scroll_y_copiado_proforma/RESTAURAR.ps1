# RESTAURAR.ps1 - Restaura los 8 archivos antes de las mejoras de scroll lateral y copiado proforma
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$rootDir = (Get-Item "$scriptDir/../../..").FullName

$files = @(
    "lib/features/tickets/presentation/widgets/tabla_desplazable_widget.dart",
    "lib/features/tickets/presentation/widgets/panel_proforma_costos_evaluacion_widget.dart",
    "lib/features/tickets/presentation/pages/revision_evaluacion_tecnica_page.dart",
    "lib/features/tickets/presentation/pages/revision_evaluacion_mantenimiento_page.dart",
    "lib/features/tickets/presentation/pages/GenerarCotizacionPage.dart",
    "lib/features/tickets/presentation/pages/detalle_proforma_page.dart",
    "lib/features/tickets/presentation/pages/detalle_ticket_page.dart",
    "lib/features/asistencia_sitio/presentation/widgets/seccion_asistencia_sitio_evaluacion.dart"
)

foreach ($f in $files) {
    $src = "$scriptDir/$f.respaldo"
    $dest = "$rootDir/$f"
    if (Test-Path $src) {
        Copy-Item -Path $src -Destination $dest -Force
        Write-Host "Restaurado: $f" -ForegroundColor Green
    } else {
        Write-Host "No encontrado: $src" -ForegroundColor Red
    }
}
Write-Host "Restauracion completada." -ForegroundColor Cyan