$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: maquinaria_diseno_presentacion
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "confirmar_recepcion_page.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\pages\confirmar_recepcion_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "estado_inicial_maquinaria_page.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\pages\estado_inicial_maquinaria_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "estado_maquinaria_page.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\pages\estado_maquinaria_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "generar_requerimiento_page.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\pages\generar_requerimiento_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "historial_activo_page.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\pages\historial_activo_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "reporte_maquinaria_page.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\pages\reporte_maquinaria_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "salida_maquinaria_page.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\pages\salida_maquinaria_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "aviso_accesorios_widget.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\aviso_accesorios_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "aviso_hallazgos_dialog.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\aviso_hallazgos_dialog.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "barra_guardar_widget.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\barra_guardar_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "cierre_view.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\cierre_view.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "datos_logisticos_form.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\datos_logisticos_form.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "editar_estado_activo_dialog.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\editar_estado_activo_dialog.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "fila_historial_widget.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\fila_historial_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "item_checklist_widget.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\item_checklist_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "resumen_estado_widget.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\resumen_estado_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "seccion_checklist_view.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\seccion_checklist_view.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "selector_archivo_widget.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\selector_archivo_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "tarjeta_activo_estado_widget.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\tarjeta_activo_estado_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "tarjeta_estado_activo_widget.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\tarjeta_estado_activo_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "tarjeta_propuesta_requerimiento_widget.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\tarjeta_propuesta_requerimiento_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "tarjeta_sistema_widget.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\widgets\tarjeta_sistema_widget.dart") -Force
$n = Join-Path $raiz "lib\features\maquinaria\presentation\widgets\estilo_maquinaria.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: maquinaria_diseno_presentacion" -ForegroundColor Green
