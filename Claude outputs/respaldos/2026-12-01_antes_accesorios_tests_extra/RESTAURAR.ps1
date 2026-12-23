$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: accesorios_tests_extra
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "resumen_tarjeta_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\resumen_tarjeta_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "validacion_movimiento_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\validacion_movimiento_test.dart") -Force
Write-Host "Restauración completa: accesorios_tests_extra" -ForegroundColor Green
