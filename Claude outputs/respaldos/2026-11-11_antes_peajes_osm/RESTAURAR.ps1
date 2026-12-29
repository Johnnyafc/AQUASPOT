# RESTAURAR.ps1 - Restauración previa a peajes OSM
Continue = 'Stop'
Copy-Item 'calculador_peajes_ruta_service.dart.respaldo' '../../../lib/core/mapa_rutas/domain/services/calculador_peajes_ruta_service.dart' -Force
if (Test-Path '../../../test/core/mapa_rutas/catalogo_peajes_osm_test.dart') {
    Remove-Item '../../../test/core/mapa_rutas/catalogo_peajes_osm_test.dart' -Force
}
if (Test-Path '../../../.ai/peajes_reporte.md') {
    Remove-Item '../../../.ai/peajes_reporte.md' -Force
}
Write-Host 'Restauracion completada con exito.'
