$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: reporte_garantias_entrega
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "reporte_semanal_entity.dart.respaldo") (Join-Path $raiz "lib\features\reportes\domain\entities\reporte_semanal_entity.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "reporte_semanal_service.dart.respaldo") (Join-Path $raiz "lib\features\reportes\domain\services\reporte_semanal_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "columnas_reporte_service.dart.respaldo") (Join-Path $raiz "lib\features\reportes\domain\services\columnas_reporte_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "tabla_por_equipo_reporte_widget.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\widgets\tabla_por_equipo_reporte_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "tabla_detalle_reporte_widget.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\widgets\tabla_detalle_reporte_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "reporte_semanal_page.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\pages\reporte_semanal_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "generador_pdf_reporte_semanal.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\services\generador_pdf_reporte_semanal.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "columnas_reporte_service_test.dart.respaldo") (Join-Path $raiz "test\features\reportes\columnas_reporte_service_test.dart") -Force
$n = Join-Path $raiz "lib\features\reportes\domain\services\entrega_facturacion_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\reportes\domain\services\garantias_reporte_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\reportes\presentation\widgets\tabla_garantias_reporte_widget.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\reportes\entrega_facturacion_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\reportes\garantias_reporte_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: reporte_garantias_entrega" -ForegroundColor Green
