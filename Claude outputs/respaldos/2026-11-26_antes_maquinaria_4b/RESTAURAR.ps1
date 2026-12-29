$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: maquinaria_4b
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "menu_principal_service.dart.respaldo") (Join-Path $raiz "lib\features\auth\domain\services\menu_principal_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "main_menu_page.dart.respaldo") (Join-Path $raiz "lib\features\auth\presentation\pages\main_menu_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "menu_principal_test.dart.respaldo") (Join-Path $raiz "test\menu_principal_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "injection_container.dart.respaldo") (Join-Path $raiz "lib\injection_container.dart") -Force
$n = Join-Path $raiz "lib\features\maquinaria\presentation\cubit\estado_maquinaria_cubit.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\presentation\cubit\historial_activo_cubit.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\presentation\cubit\reporte_maquinaria_cubit.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\presentation\pages\estado_maquinaria_page.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\presentation\pages\historial_activo_page.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\presentation\pages\reporte_maquinaria_page.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\presentation\widgets\resumen_estado_widget.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\presentation\widgets\tarjeta_activo_estado_widget.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\presentation\widgets\fila_historial_widget.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\presentation\services\generador_excel_maquinaria.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\estado_maquinaria_cubit_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\historial_activo_cubit_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\reporte_maquinaria_cubit_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\generador_excel_maquinaria_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\tarjeta_activo_estado_widget_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\resumen_estado_widget_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\fila_historial_widget_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: maquinaria_4b" -ForegroundColor Green
