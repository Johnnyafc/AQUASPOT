$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: stock_neto_compras_validacion_despacho
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "GestionComprasPage.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\GestionComprasPage.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "validacion_bodega_compras_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\validacion_bodega_compras_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "despacho_ticket_bodega_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\despacho_ticket_bodega_page.dart") -Force
$n = Join-Path $raiz "lib\features\tickets\domain\services\disponibilidad_stock_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\disponibilidad_stock_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: stock_neto_compras_validacion_despacho" -ForegroundColor Green
