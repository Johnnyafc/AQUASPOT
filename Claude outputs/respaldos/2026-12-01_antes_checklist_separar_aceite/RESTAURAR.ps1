$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: checklist_separar_aceite
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "checklist_maquinaria_catalogo.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\services\checklist_maquinaria_catalogo.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "checklist_catalogo_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\checklist_catalogo_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "checklist_service_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\checklist_service_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "validacion_movimiento_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\validacion_movimiento_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "validacion_retorno_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\validacion_retorno_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "registrar_movimiento_usecase_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\registrar_movimiento_usecase_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "constructor_movimiento_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\constructor_movimiento_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "salida_maquinaria_cubit_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\salida_maquinaria_cubit_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "retorno_maquinaria_cubit_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\retorno_maquinaria_cubit_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "resumen_tarjeta_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\resumen_tarjeta_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "resumen_inspeccion_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\resumen_inspeccion_test.dart") -Force
Write-Host "Restauración completa: checklist_separar_aceite" -ForegroundColor Green
