$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: maquinaria_2a
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "validacion_movimiento_service.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\services\validacion_movimiento_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "maquinaria_repository.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\repositories\maquinaria_repository.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "maquinaria_remote_datasource.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\data\datasources\maquinaria_remote_datasource.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "maquinaria_remote_datasource_impl.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\data\datasources\maquinaria_remote_datasource_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "maquinaria_repository_impl.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\data\repositories\maquinaria_repository_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "recepcion_usecases_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\recepcion_usecases_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "registrar_movimiento_usecase_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\registrar_movimiento_usecase_test.dart") -Force
$n = Join-Path $raiz "lib\features\maquinaria\domain\entities\referencia_salida.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\entities\opciones_retorno.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\services\referencia_salida_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\services\regla_retorno_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\services\retorno_activos_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\usecases\listar_activos_en_camaronera_usecase.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\usecases\obtener_salidas_referencia_usecase.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\usecases\listar_estados_activos_usecase.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\usecases\guardar_estado_activo_usecase.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\referencia_salida_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\regla_retorno_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\retorno_activos_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\validacion_retorno_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\retorno_usecases_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: maquinaria_2a" -ForegroundColor Green
