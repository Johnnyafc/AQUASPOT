$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: proforma_sin_adicionales_con_asistencia
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "proforma_editable_widget.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\widgets\proforma_editable_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "proforma_editable_service.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\services\proforma_editable_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "GenerarCotizacionPage.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\GenerarCotizacionPage.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "proforma_editable_service_test.dart.respaldo") (Join-Path $raiz "test\features\tickets\proforma_editable_service_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "proforma_editable_widget_test.dart.respaldo") (Join-Path $raiz "test\features\tickets\proforma_editable_widget_test.dart") -Force
Write-Host "Restauración completa: proforma_sin_adicionales_con_asistencia" -ForegroundColor Green
