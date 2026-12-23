$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: reporte_semanal_barra_flotante_v5
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "barra_filtros_reporte_widget.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\widgets\barra_filtros_reporte_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "barra_filtros_reporte_widget_test.dart.respaldo") (Join-Path $raiz "test\features\reportes\barra_filtros_reporte_widget_test.dart") -Force
Write-Host "Restauración completa: reporte_semanal_barra_flotante_v5" -ForegroundColor Green
