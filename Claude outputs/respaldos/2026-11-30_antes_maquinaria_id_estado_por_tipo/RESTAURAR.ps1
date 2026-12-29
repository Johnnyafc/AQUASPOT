$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: maquinaria_id_estado_por_tipo
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "estado_activo_service.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\services\estado_activo_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "maquinaria_remote_datasource.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\data\datasources\maquinaria_remote_datasource.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "maquinaria_remote_datasource_impl.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\data\datasources\maquinaria_remote_datasource_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "maquinaria_repository_impl.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\data\repositories\maquinaria_repository_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "retorno_activos_service.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\services\retorno_activos_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "filas_estado_activos_service.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\services\filas_estado_activos_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "estados_activos_cubit.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\cubit\estados_activos_cubit.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "estado_activo_service_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\estado_activo_service_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "retorno_activos_service_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\retorno_activos_service_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "filas_estado_activos_service_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\filas_estado_activos_service_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "retorno_maquinaria_cubit_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\retorno_maquinaria_cubit_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "retorno_usecases_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\retorno_usecases_test.dart") -Force
Write-Host "Restauración completa: maquinaria_id_estado_por_tipo" -ForegroundColor Green
