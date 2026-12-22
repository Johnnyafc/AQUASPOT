$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: estado_maquinaria_por_categoria
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "estado_maquinaria_cubit.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\cubit\estado_maquinaria_cubit.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "estado_maquinaria_page.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\pages\estado_maquinaria_page.dart") -Force
$n = Join-Path $raiz "lib\features\maquinaria\domain\entities\categoria_activo.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\entities\grupo_estado_activos.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\services\categoria_activo_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\categoria_activo_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: estado_maquinaria_por_categoria" -ForegroundColor Green
