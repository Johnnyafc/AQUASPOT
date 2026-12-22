$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: por_hacer_cotizado
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "horas_hombre_dashboard_entity.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\entities\horas_hombre_dashboard_entity.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "horas_hombre_dashboard_service.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\services\horas_hombre_dashboard_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "seccion_mano_de_obra_widget.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\widgets\seccion_mano_de_obra_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "horas_hombre_dashboard_service_test.dart.respaldo") (Join-Path $raiz "test\features\tickets\horas_hombre_dashboard_service_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "seccion_mano_de_obra_widget_test.dart.respaldo") (Join-Path $raiz "test\features\tickets\seccion_mano_de_obra_widget_test.dart") -Force
Write-Host "Restauración completa: por_hacer_cotizado" -ForegroundColor Green
