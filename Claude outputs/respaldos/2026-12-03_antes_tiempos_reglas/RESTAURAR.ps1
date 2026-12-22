$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: tiempos_reglas
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "tiempos_por_proceso_service.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\services\tiempos_por_proceso_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "dashboard_tickets_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\dashboard_tickets_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "tiempos_por_proceso_test.dart.respaldo") (Join-Path $raiz "test\tiempos_por_proceso_test.dart") -Force
Write-Host "Restauración completa: tiempos_reglas" -ForegroundColor Green
