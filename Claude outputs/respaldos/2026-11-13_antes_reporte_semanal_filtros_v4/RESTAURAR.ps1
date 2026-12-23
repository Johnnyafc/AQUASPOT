$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: reporte_semanal_filtros_v4
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "barra_filtros_reporte_widget.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\widgets\barra_filtros_reporte_widget.dart") -Force
Write-Host "Restauración completa: reporte_semanal_filtros_v4" -ForegroundColor Green
