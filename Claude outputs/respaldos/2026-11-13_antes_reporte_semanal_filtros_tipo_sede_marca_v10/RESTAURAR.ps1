$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: reporte_semanal_filtros_tipo_sede_marca_v10
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "reporte_semanal_entity.dart.respaldo") (Join-Path $raiz "lib\features\reportes\domain\entities\reporte_semanal_entity.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "reporte_semanal_service.dart.respaldo") (Join-Path $raiz "lib\features\reportes\domain\services\reporte_semanal_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "reporte_semanal_cubit.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\bloc\reporte_semanal_cubit.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "barra_filtros_reporte_widget.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\widgets\barra_filtros_reporte_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "tabla_pendientes_facturar_widget.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\widgets\tabla_pendientes_facturar_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "tabla_por_equipo_reporte_widget.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\widgets\tabla_por_equipo_reporte_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "generador_pdf_reporte_semanal.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\services\generador_pdf_reporte_semanal.dart") -Force
Write-Host "Restauración completa: reporte_semanal_filtros_tipo_sede_marca_v10" -ForegroundColor Green
