$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: estado_cubit_test_grupos
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "estado_maquinaria_cubit_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\estado_maquinaria_cubit_test.dart") -Force
Write-Host "Restauración completa: estado_cubit_test_grupos" -ForegroundColor Green
