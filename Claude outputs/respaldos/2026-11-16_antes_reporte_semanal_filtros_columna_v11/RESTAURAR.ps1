$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: reporte_semanal_filtros_columna_v11
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "reporte_semanal_state.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\bloc\reporte_semanal_state.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "reporte_semanal_cubit.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\bloc\reporte_semanal_cubit.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "reporte_semanal_page.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\pages\reporte_semanal_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "tabla_detalle_reporte_widget.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\widgets\tabla_detalle_reporte_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "tabla_pendientes_facturar_widget.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\widgets\tabla_pendientes_facturar_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "barra_filtros_reporte_widget.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\widgets\barra_filtros_reporte_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "generador_pdf_reporte_semanal.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\services\generador_pdf_reporte_semanal.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "reporte_semanal_cubit_test.dart.respaldo") (Join-Path $raiz "test\features\reportes\reporte_semanal_cubit_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "reporte_semanal_widgets_regresion_test.dart.respaldo") (Join-Path $raiz "test\features\reportes\reporte_semanal_widgets_regresion_test.dart") -Force
$n = Join-Path $raiz "lib\features\reportes\domain\entities\filtro_tabla_entity.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\reportes\domain\services\columnas_reporte_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\reportes\domain\services\filtro_tabla_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\reportes\presentation\widgets\encabezado_filtrable_widget.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\reportes\presentation\widgets\resumen_filtros_tabla_widget.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\reportes\filtro_tabla_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\reportes\columnas_reporte_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\reportes\encabezado_filtrable_widget_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: reporte_semanal_filtros_columna_v11" -ForegroundColor Green
