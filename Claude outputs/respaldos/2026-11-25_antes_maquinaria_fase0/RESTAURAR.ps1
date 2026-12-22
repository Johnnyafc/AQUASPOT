$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: maquinaria_fase0
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "rol_usuario.dart.respaldo") (Join-Path $raiz "lib\core\enum\rol_usuario.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "usuario_model.dart.respaldo") (Join-Path $raiz "lib\features\auth\data\models\usuario_model.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "auth_remote_datasource.dart.respaldo") (Join-Path $raiz "lib\features\auth\data\datasources\auth_remote_datasource.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "menu_principal_service.dart.respaldo") (Join-Path $raiz "lib\features\auth\domain\services\menu_principal_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "main_menu_page.dart.respaldo") (Join-Path $raiz "lib\features\auth\presentation\pages\main_menu_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "menu_principal_test.dart.respaldo") (Join-Path $raiz "test\menu_principal_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "firestore.rules.respaldo") (Join-Path $raiz "firestore.rules") -Force
$n = Join-Path $raiz "lib\core\enum\rol_usuario_placeholder_no_existe.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: maquinaria_fase0" -ForegroundColor Green

# Extra (storage.rules estaba fuera del respaldo original):
Copy-Item -Force "$PSScriptRoot\storage.rules.respaldo" "$PSScriptRoot\..\..\storage.rules"
# Y la pantalla provisional (archivo nuevo de la fase 0):
Remove-Item -Force "$PSScriptRoot\..\..\..\lib\features\maquinaria\presentation\pages\maquinaria_en_construccion_page.dart" -ErrorAction SilentlyContinue
