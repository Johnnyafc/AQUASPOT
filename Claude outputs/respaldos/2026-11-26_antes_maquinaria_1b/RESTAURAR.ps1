$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: maquinaria_1b
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "validacion_movimiento_service.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\services\validacion_movimiento_service.dart") -Force
$n = Join-Path $raiz "lib\features\maquinaria\domain\entities\item_inspeccion.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\entities\seccion_inspeccion.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\entities\confirmacion_recepcion.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\entities\movimiento_maquinaria.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\entities\estado_activo.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\entities\configuracion_maquinaria.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\repositories\maquinaria_repository.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\services\codigo_movimiento_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\services\estado_activo_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\services\constructor_movimiento_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\usecases\obtener_configuracion_maquinaria_usecase.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\usecases\obtener_personal_por_rol_usecase.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\usecases\obtener_ultimo_horometro_usecase.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\usecases\registrar_movimiento_usecase.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\usecases\listar_recepciones_pendientes_usecase.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\usecases\confirmar_recepcion_usecase.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\data\models\movimiento_maquinaria_model.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\data\models\estado_activo_model.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\data\datasources\maquinaria_remote_datasource.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\data\datasources\maquinaria_remote_datasource_impl.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\data\repositories\maquinaria_repository_impl.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\codigo_movimiento_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\estado_activo_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\constructor_movimiento_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\movimiento_model_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\estado_activo_model_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\registrar_movimiento_usecase_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\recepcion_usecases_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: maquinaria_1b" -ForegroundColor Green
