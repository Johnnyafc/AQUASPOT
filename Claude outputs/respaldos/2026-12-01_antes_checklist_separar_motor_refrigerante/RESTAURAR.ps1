$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: checklist_separar_motor_refrigerante
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "checklist_maquinaria_catalogo.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\services\checklist_maquinaria_catalogo.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "checklist_catalogo_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\checklist_catalogo_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "constructor_movimiento_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\constructor_movimiento_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "checklist_service_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\checklist_service_test.dart") -Force
Write-Host "Restauración completa: checklist_separar_motor_refrigerante" -ForegroundColor Green
