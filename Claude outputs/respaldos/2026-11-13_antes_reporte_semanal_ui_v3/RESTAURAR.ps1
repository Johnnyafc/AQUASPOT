$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: reporte_semanal_ui_v3
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "barra_filtros_reporte_widget.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\widgets\barra_filtros_reporte_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "pasteles_estado_reporte_widget.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\widgets\pasteles_estado_reporte_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "tabla_detalle_reporte_widget.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\widgets\tabla_detalle_reporte_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "tabla_pendientes_facturar_widget.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\widgets\tabla_pendientes_facturar_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "tabla_por_equipo_reporte_widget.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\widgets\tabla_por_equipo_reporte_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "tarjetas_resumen_reporte_widget.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\widgets\tarjetas_resumen_reporte_widget.dart") -Force
Write-Host "Restauración completa: reporte_semanal_ui_v3" -ForegroundColor Green
