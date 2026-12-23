$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: maquinaria_borrador_salida_retorno
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "salida_maquinaria_cubit.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\cubit\salida_maquinaria_cubit.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "salida_maquinaria_state.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\cubit\salida_maquinaria_state.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "salida_maquinaria_page.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\pages\salida_maquinaria_page.dart") -Force
$n = Join-Path $raiz "lib\features\maquinaria\domain\services\borrador_movimiento_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\borrador_movimiento_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\salida_maquinaria_cubit_borrador_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: maquinaria_borrador_salida_retorno" -ForegroundColor Green
