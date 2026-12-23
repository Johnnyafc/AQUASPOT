$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: reporte_semanal_pdf_perf_pasteles_v7
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "generador_pdf_reporte_semanal.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\services\generador_pdf_reporte_semanal.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "reporte_semanal_cubit.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\bloc\reporte_semanal_cubit.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "reporte_semanal_page.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\pages\reporte_semanal_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "pasteles_estado_reporte_widget.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\widgets\pasteles_estado_reporte_widget.dart") -Force
Write-Host "Restauración completa: reporte_semanal_pdf_perf_pasteles_v7" -ForegroundColor Green
