$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: proforma_editable_comercial
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "cambio_material_entity.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\entities\cambio_material_entity.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "cambios_materiales_widget.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\widgets\cambios_materiales_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "proforma_costos_evaluacion_service.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\services\proforma_costos_evaluacion_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "panel_proforma_costos_evaluacion_widget.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\widgets\panel_proforma_costos_evaluacion_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "GenerarCotizacionPage.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\GenerarCotizacionPage.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_bloc.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\bloc\ticket_bloc.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "proforma_costos_evaluacion_service_test.dart.respaldo") (Join-Path $raiz "test\features\tickets\proforma_costos_evaluacion_service_test.dart") -Force
$n = Join-Path $raiz "lib\features\tickets\domain\services\proforma_editable_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\domain\services\cambios_proforma_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\presentation\widgets\proforma_editable_widget.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\presentation\widgets\dialogo_linea_proforma.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\presentation\widgets\dialogo_agregar_actividad_proforma.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\proforma_editable_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\cambios_proforma_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\cambio_material_entity_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\proforma_editable_widget_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: proforma_editable_comercial" -ForegroundColor Green
