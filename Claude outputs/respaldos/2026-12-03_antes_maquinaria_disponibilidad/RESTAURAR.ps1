$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: maquinaria_disponibilidad
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "estado_activo.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\entities\estado_activo.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "estado_activo_model.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\data\models\estado_activo_model.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "estado_activo_service.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\services\estado_activo_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "maquinaria_remote_datasource.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\data\datasources\maquinaria_remote_datasource.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "maquinaria_remote_datasource_impl.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\data\datasources\maquinaria_remote_datasource_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "maquinaria_repository_impl.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\data\repositories\maquinaria_repository_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "maquinaria_repository.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\repositories\maquinaria_repository.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "salida_maquinaria_cubit.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\cubit\salida_maquinaria_cubit.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "salida_maquinaria_state.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\cubit\salida_maquinaria_state.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "datos_logisticos_form.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\datos_logisticos_form.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "tarjeta_activo_estado_widget.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\tarjeta_activo_estado_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "tarjeta_estado_activo_widget.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\tarjeta_estado_activo_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "estado_maquinaria_cubit.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\cubit\estado_maquinaria_cubit.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "estado_maquinaria_page.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\pages\estado_maquinaria_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "resumen_estado_maquinaria_service.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\services\resumen_estado_maquinaria_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "injection_container.dart.respaldo") (Join-Path $raiz "lib\injection_container.dart") -Force
Write-Host "Restauración completa: maquinaria_disponibilidad" -ForegroundColor Green
