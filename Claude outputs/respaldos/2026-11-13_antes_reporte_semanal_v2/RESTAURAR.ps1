$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: reporte_semanal_v2
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "menu_principal_service.dart.respaldo") (Join-Path $raiz "lib\features\auth\domain\services\menu_principal_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "main_menu_page.dart.respaldo") (Join-Path $raiz "lib\features\auth\presentation\pages\main_menu_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "injection_container.dart.respaldo") (Join-Path $raiz "lib\injection_container.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "menu_principal_test.dart.respaldo") (Join-Path $raiz "test\menu_principal_test.dart") -Force
Write-Host "Restauración completa: reporte_semanal_v2" -ForegroundColor Green
