$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: maquinaria_3a
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "mantenimiento_interno_entity.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\entities\mantenimiento_interno_entity.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "mantenimiento_interno_model.dart.respaldo") (Join-Path $raiz "lib\features\tickets\data\models\mantenimiento_interno_model.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_repository.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\repositories\ticket_repository.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_repository_impl.dart.respaldo") (Join-Path $raiz "lib\features\tickets\data\repositories\ticket_repository_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_remote_datasource.dart.respaldo") (Join-Path $raiz "lib\features\tickets\data\datasources\ticket_remote_datasource.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_remote_datasource_impl.dart.respaldo") (Join-Path $raiz "lib\features\tickets\data\datasources\ticket_remote_datasource_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "movimiento_maquinaria.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\entities\movimiento_maquinaria.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "movimiento_maquinaria_model.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\data\models\movimiento_maquinaria_model.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "maquinaria_repository.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\repositories\maquinaria_repository.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "maquinaria_repository_impl.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\data\repositories\maquinaria_repository_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "maquinaria_remote_datasource.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\data\datasources\maquinaria_remote_datasource.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "maquinaria_remote_datasource_impl.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\data\datasources\maquinaria_remote_datasource_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "borrador_mantenimiento_test.dart.respaldo") (Join-Path $raiz "test\borrador_mantenimiento_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "comercial_edita_repuestos_venta_test.dart.respaldo") (Join-Path $raiz "test\comercial_edita_repuestos_venta_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "creacion_codigos_mantenimiento_test.dart.respaldo") (Join-Path $raiz "test\creacion_codigos_mantenimiento_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "creacion_codigos_venta_test.dart.respaldo") (Join-Path $raiz "test\creacion_codigos_venta_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "entrega_venta_test.dart.respaldo") (Join-Path $raiz "test\entrega_venta_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "evaluacion_mantenimiento_test.dart.respaldo") (Join-Path $raiz "test\evaluacion_mantenimiento_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "barra_filtros_reporte_widget_test.dart.respaldo") (Join-Path $raiz "test\features\reportes\barra_filtros_reporte_widget_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "reporte_semanal_cubit_test.dart.respaldo") (Join-Path $raiz "test\features\reportes\reporte_semanal_cubit_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "reservas_stock_cubit_test.dart.respaldo") (Join-Path $raiz "test\features\tickets\reservas_stock_cubit_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "reserva_aprobada_service_test.dart.respaldo") (Join-Path $raiz "test\features\tickets\reserva_aprobada_service_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "formulario_mantenimiento_test.dart.respaldo") (Join-Path $raiz "test\formulario_mantenimiento_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "venta_compras_en_paralelo_test.dart.respaldo") (Join-Path $raiz "test\venta_compras_en_paralelo_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "recepcion_usecases_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\recepcion_usecases_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "registrar_movimiento_usecase_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\registrar_movimiento_usecase_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "retorno_usecases_test.dart.respaldo") (Join-Path $raiz "test\features\maquinaria\retorno_usecases_test.dart") -Force
$n = Join-Path $raiz "lib\features\tickets\domain\entities\origen_inspeccion.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\domain\services\origen_inspeccion_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\data\models\origen_inspeccion_model.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\entities\hallazgo_inspeccion.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\entities\propuesta_requerimiento.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\services\hallazgos_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\usecases\preparar_requerimientos_usecase.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\maquinaria\domain\usecases\generar_requerimiento_usecase.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\hallazgos_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\origen_inspeccion_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\origen_inspeccion_model_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\generar_requerimiento_usecase_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\maquinaria\movimiento_requerimientos_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: maquinaria_3a" -ForegroundColor Green
