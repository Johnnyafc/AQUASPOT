# RESTAURAR.ps1 - Restaura los 17 archivos antes de las modificaciones de Informe PDF y Bomba de Transferencia
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$rootDir = (Get-Item "$scriptDir/../../..").FullName

$files = @(
    "lib/core/enum/ticket_enums.dart",
    "lib/features/tickets/presentation/widgets/custom_dropdown.dart",
    "lib/features/tickets/presentation/widgets/sections/confirmacion_equipo_section.dart",
    "lib/features/tickets/presentation/widgets/venta_repuesto_form_widget.dart",
    "lib/features/tickets/domain/constant/catalogo_equipos_constants.dart",
    "lib/features/tickets/domain/services/flujo_reportes_automaticos_service.dart",
    "lib/features/tickets/domain/services/visibilidad_segmento_service.dart",
    "lib/features/asistencia_sitio/domain/services/calculo_asistencia_sitio_service.dart",
    "lib/features/catalogo/domain/services/costo_repuesto_service.dart",
    "lib/features/tickets/presentation/services/generador_pdf_evaluacion.dart",
    "lib/features/tickets/presentation/services/generador_excel_evaluacion.dart",
    "lib/features/tickets/presentation/pages/evaluacion_tecnica_page.dart",
    "lib/features/tickets/presentation/pages/GenerarCotizacionPage.dart",
    "lib/features/tickets/presentation/pages/historial_tickets_page.dart",
    "lib/features/tickets/presentation/pages/subir_evidencia_trabajo_page.dart",
    "lib/features/tickets/data/models/ticket_model.dart",
    "functions/src/index.ts"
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