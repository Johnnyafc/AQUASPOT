$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: reporte_sin_ot
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "reporte_semanal_service.dart.respaldo") (Join-Path $raiz "lib\features\reportes\domain\services\reporte_semanal_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "reporte_semanal_service_test.dart.respaldo") (Join-Path $raiz "test\features\reportes\reporte_semanal_service_test.dart") -Force
Write-Host "Restauración completa: reporte_sin_ot" -ForegroundColor Green
