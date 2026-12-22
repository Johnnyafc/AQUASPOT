$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: maquinaria_discrepancia
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "movimiento_maquinaria.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\entities\movimiento_maquinaria.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "movimiento_maquinaria_model.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\data\models\movimiento_maquinaria_model.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "maquinaria_repository.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\repositories\maquinaria_repository.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "maquinaria_repository_impl.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\data\repositories\maquinaria_repository_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "maquinaria_remote_datasource.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\data\datasources\maquinaria_remote_datasource.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "maquinaria_remote_datasource_impl.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\data\datasources\maquinaria_remote_datasource_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "confirmar_recepcion_cubit.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\cubit\confirmar_recepcion_cubit.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "confirmar_recepcion_page.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\pages\confirmar_recepcion_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "firestore.rules.respaldo") (Join-Path $raiz "firestore.rules") -Force
Copy-Item (Join-Path $PSScriptRoot "injection_container.dart.respaldo") (Join-Path $raiz "lib\injection_container.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "menu_principal_service.dart.respaldo") (Join-Path $raiz "lib\features\auth\domain\services\menu_principal_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "main_menu_page.dart.respaldo") (Join-Path $raiz "lib\features\auth\presentation\pages\main_menu_page.dart") -Force
Write-Host "Restauración completa: maquinaria_discrepancia" -ForegroundColor Green
