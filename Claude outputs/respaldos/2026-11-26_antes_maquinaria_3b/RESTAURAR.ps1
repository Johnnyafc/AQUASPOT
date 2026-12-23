$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: maquinaria_3b
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "salida_maquinaria_page.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\pages\salida_maquinaria_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "confirmar_recepcion_page.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\pages\confirmar_recepcion_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "confirmar_recepcion_cubit.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\cubit\confirmar_recepcion_cubit.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "evaluacion_mantenimiento_cubit.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\bloc\evaluacion_mantenimiento_cubit.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "evaluacion_mantenimiento_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\evaluacion_mantenimiento_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "mantenimiento_interno_entity.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\entities\mantenimiento_interno_entity.dart") -Force
$n = Join-Path $raiz "lib\features\tickets\domain\usecases\dar_de_baja_componente_usecase.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\domain\usecases\anular_requerimiento_inspeccion_usecase.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\presentation\widgets\hallazgos_inspeccion_card.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\presentation\widgets\dialogo_motivo_baja.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\presentation\cubit\generar_requerimiento_cubit.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\presentation\pages\generar_requerimiento_page.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\presentation\widgets\tarjeta_propuesta_requerimiento_widget.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\presentation\widgets\aviso_hallazgos_dialog.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\generar_requerimiento_cubit_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\tarjeta_propuesta_requerimiento_widget_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\aviso_hallazgos_dialog_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\baja_y_anulacion_usecases_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\hallazgos_inspeccion_card_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\evaluacion_cubit_baja_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: maquinaria_3b" -ForegroundColor Green
