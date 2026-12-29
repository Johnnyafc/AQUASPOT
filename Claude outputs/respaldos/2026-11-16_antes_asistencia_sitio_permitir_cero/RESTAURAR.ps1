$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: asistencia_sitio_permitir_cero
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "calculo_asistencia_sitio_service.dart.respaldo") (Join-Path $raiz "lib\features\asistencia_sitio\domain\services\calculo_asistencia_sitio_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "seccion_asistencia_sitio_evaluacion.dart.respaldo") (Join-Path $raiz "lib\features\asistencia_sitio\presentation\widgets\seccion_asistencia_sitio_evaluacion.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "calculo_asistencia_sitio_service_test.dart.respaldo") (Join-Path $raiz "test\features\asistencia_sitio\domain\services\calculo_asistencia_sitio_service_test.dart") -Force
Write-Host "Restauración completa: asistencia_sitio_permitir_cero" -ForegroundColor Green
