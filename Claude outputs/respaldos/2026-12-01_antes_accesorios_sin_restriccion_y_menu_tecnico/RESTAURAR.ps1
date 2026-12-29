$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: accesorios_sin_restriccion_y_menu_tecnico
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "checklist_maquinaria_catalogo.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\services\checklist_maquinaria_catalogo.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "referencia_salida_service.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\services\referencia_salida_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "menu_principal_service.dart.respaldo") (Join-Path $raiz "lib\features\auth\domain\services\menu_principal_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "menu_principal_test.dart.respaldo") (Join-Path $raiz "test\menu_principal_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "referencia_salida_service_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\referencia_salida_service_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "checklist_catalogo_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\checklist_catalogo_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "checklist_service_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\checklist_service_test.dart") -Force
Write-Host "Restauración completa: accesorios_sin_restriccion_y_menu_tecnico" -ForegroundColor Green
