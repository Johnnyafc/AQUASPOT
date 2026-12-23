$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: historial_por_tipo
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "historial_activo_service.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\services\historial_activo_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "historial_activo_cubit.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\cubit\historial_activo_cubit.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "historial_activo_page.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\pages\historial_activo_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "estado_maquinaria_page.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\pages\estado_maquinaria_page.dart") -Force
$n = Join-Path $raiz "test\features\maquinaria\historial_activo_por_tipo_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: historial_por_tipo" -ForegroundColor Green
