$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: prefijo_vent_ventas
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "codigo_requerimiento_service.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\services\codigo_requerimiento_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "codigo_requerimiento_test.dart.respaldo") (Join-Path $raiz "test\codigo_requerimiento_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "index.ts.respaldo") (Join-Path $raiz "functions\src\index.ts") -Force
Copy-Item (Join-Path $PSScriptRoot "facturacion_parser.py.respaldo") (Join-Path $raiz "tool\colab\facturacion_parser.py") -Force
Copy-Item (Join-Path $PSScriptRoot "facturacion_colab.py.respaldo") (Join-Path $raiz "tool\colab\facturacion_colab.py") -Force
Copy-Item (Join-Path $PSScriptRoot "test_facturacion_parser.py.respaldo") (Join-Path $raiz "tool\colab\tests\test_facturacion_parser.py") -Force
Write-Host "Restauración completa: prefijo_vent_ventas" -ForegroundColor Green
