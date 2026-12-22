$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: servicio_pintura_caracol
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "evaluacion_tecnica_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\evaluacion_tecnica_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "GenerarCotizacionPage.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\GenerarCotizacionPage.dart") -Force
$n = Join-Path $raiz "lib\features\tickets\domain\services\servicio_pintura_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\servicio_pintura_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: servicio_pintura_caracol" -ForegroundColor Green
