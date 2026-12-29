$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: maquinaria_2b
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "salida_maquinaria_state.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\cubit\salida_maquinaria_state.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "salida_maquinaria_cubit.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\cubit\salida_maquinaria_cubit.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "datos_logisticos_form.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\datos_logisticos_form.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "item_checklist_widget.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\item_checklist_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "seccion_checklist_view.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\seccion_checklist_view.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "salida_maquinaria_page.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\pages\salida_maquinaria_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "menu_principal_service.dart.respaldo") (Join-Path $raiz "lib\features\auth\domain\services\menu_principal_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "main_menu_page.dart.respaldo") (Join-Path $raiz "lib\features\auth\presentation\pages\main_menu_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "menu_principal_test.dart.respaldo") (Join-Path $raiz "test\menu_principal_test.dart") -Force
$n = Join-Path $raiz "lib\features\maquinaria\domain\entities\fila_estado_activo.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\services\filas_estado_activos_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\presentation\cubit\estados_activos_cubit.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\presentation\pages\estado_inicial_maquinaria_page.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\presentation\widgets\tarjeta_estado_activo_widget.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\presentation\widgets\editar_estado_activo_dialog.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\presentation\widgets\aviso_accesorios_widget.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\retorno_maquinaria_cubit_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\item_checklist_retorno_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\aviso_accesorios_widget_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\filas_estado_activos_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\estados_activos_cubit_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: maquinaria_2b" -ForegroundColor Green
