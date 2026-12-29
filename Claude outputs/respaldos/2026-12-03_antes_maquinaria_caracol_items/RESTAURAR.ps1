$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: maquinaria_caracol_items
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "checklist_maquinaria_catalogo.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\services\checklist_maquinaria_catalogo.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "checklist_catalogo_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\checklist_catalogo_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "checklist_service_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\checklist_service_test.dart") -Force
Write-Host "Restauración completa: maquinaria_caracol_items" -ForegroundColor Green
