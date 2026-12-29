$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: maquinaria_no_lleva
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "respuesta_item.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\entities\respuesta_item.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "item_inspeccion.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\entities\item_inspeccion.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "regla_retorno_service.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\services\regla_retorno_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "reporte_maquinaria_service.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\services\reporte_maquinaria_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "item_checklist_widget.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\item_checklist_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "seccion_checklist_view.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\seccion_checklist_view.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "salida_maquinaria_cubit.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\cubit\salida_maquinaria_cubit.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "salida_maquinaria_page.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\pages\salida_maquinaria_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "pubspec.yaml.respaldo") (Join-Path $raiz "pubspec.yaml") -Force
Write-Host "Restauración completa: maquinaria_no_lleva" -ForegroundColor Green
