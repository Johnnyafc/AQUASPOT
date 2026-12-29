$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: diagnostico_en_evaluacion
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "evaluacion_tecnica_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\evaluacion_tecnica_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "agregar_diagnostico_falla_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\agregar_diagnostico_falla_page.dart") -Force
$n = Join-Path $raiz "lib\features\tickets\domain\services\diagnostico_evaluacion_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\presentation\widgets\tarjeta_diagnostico_falla_evaluacion.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\evaluacion_tecnica_diagnostico_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: diagnostico_en_evaluacion" -ForegroundColor Green
