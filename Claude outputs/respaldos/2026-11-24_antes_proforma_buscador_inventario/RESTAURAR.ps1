$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: proforma_buscador_inventario
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "dialogo_linea_proforma.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\widgets\dialogo_linea_proforma.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "proforma_editable_service.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\services\proforma_editable_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "GenerarCotizacionPage.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\GenerarCotizacionPage.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "buscador_inventario_dialog.dart.respaldo") (Join-Path $raiz "lib\features\catalogo\presentation\widgets\buscador_inventario_dialog.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "proforma_editable_service_test.dart.respaldo") (Join-Path $raiz "test\features\tickets\proforma_editable_service_test.dart") -Force
Write-Host "Restauración completa: proforma_buscador_inventario" -ForegroundColor Green
