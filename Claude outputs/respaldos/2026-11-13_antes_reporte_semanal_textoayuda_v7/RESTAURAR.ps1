$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: reporte_semanal_textoayuda_v7
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "reporte_semanal_service.dart.respaldo") (Join-Path $raiz "lib\features\reportes\domain\services\reporte_semanal_service.dart") -Force
Write-Host "Restauración completa: reporte_semanal_textoayuda_v7" -ForegroundColor Green
