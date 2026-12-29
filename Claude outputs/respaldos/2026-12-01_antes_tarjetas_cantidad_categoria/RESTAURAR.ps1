$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: tarjetas_cantidad_categoria
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "categoria_activo_service.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\services\categoria_activo_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "categoria_activo_service_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\categoria_activo_service_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "estado_maquinaria_cubit.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\cubit\estado_maquinaria_cubit.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "resumen_estado_widget.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\resumen_estado_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "estado_maquinaria_page.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\pages\estado_maquinaria_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "resumen_estado_widget_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\resumen_estado_widget_test.dart") -Force
Write-Host "Restauración completa: tarjetas_cantidad_categoria" -ForegroundColor Green
