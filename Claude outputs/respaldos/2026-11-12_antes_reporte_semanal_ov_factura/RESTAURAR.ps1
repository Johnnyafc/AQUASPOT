$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: reporte_semanal_ov_factura
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "injection_container.dart.respaldo") (Join-Path $raiz "lib\injection_container.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "dashboard_tickets_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\dashboard_tickets_page.dart") -Force
Write-Host "Restauración completa: reporte_semanal_ov_factura" -ForegroundColor Green
