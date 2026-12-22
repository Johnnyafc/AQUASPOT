$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: dashboard_filtro_modificacion
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "dashboard_tickets_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\dashboard_tickets_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "filtro_dashboard_service.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\services\filtro_dashboard_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "filtro_dashboard_entity.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\entities\filtro_dashboard_entity.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "filtro_dashboard_service_test.dart.respaldo") (Join-Path $raiz "test\features\tickets\filtro_dashboard_service_test.dart") -Force
Write-Host "Restauración completa: dashboard_filtro_modificacion" -ForegroundColor Green
