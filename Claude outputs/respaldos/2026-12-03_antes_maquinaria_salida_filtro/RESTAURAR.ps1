$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: maquinaria_salida_filtro
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "salida_maquinaria_cubit.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\cubit\salida_maquinaria_cubit.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "salida_maquinaria_state.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\cubit\salida_maquinaria_state.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "datos_logisticos_form.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\datos_logisticos_form.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "salida_maquinaria_page.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\pages\salida_maquinaria_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "confirmar_recepcion_cubit_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\confirmar_recepcion_cubit_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "recepcion_usecases_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\recepcion_usecases_test.dart") -Force
Write-Host "Restauración completa: maquinaria_salida_filtro" -ForegroundColor Green
