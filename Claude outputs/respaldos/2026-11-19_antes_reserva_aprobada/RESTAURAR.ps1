$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: reserva_aprobada
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "item_inventario_entity.dart.respaldo") (Join-Path $raiz "lib\features\inventario\domain\entities\item_inventario_entity.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "item_inventario_model.dart.respaldo") (Join-Path $raiz "lib\features\inventario\data\models\item_inventario_model.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_entity.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\entities\ticket_entity.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_model.dart.respaldo") (Join-Path $raiz "lib\features\tickets\data\models\ticket_model.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "reserva_ticket_entity.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\entities\reserva_ticket_entity.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "reservas_activas_service.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\services\reservas_activas_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "disponibilidad_stock_service.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\services\disponibilidad_stock_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_repository.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\repositories\ticket_repository.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_repository_impl.dart.respaldo") (Join-Path $raiz "lib\features\tickets\data\repositories\ticket_repository_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_remote_datasource.dart.respaldo") (Join-Path $raiz "lib\features\tickets\data\datasources\ticket_remote_datasource.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_remote_datasource_impl.dart.respaldo") (Join-Path $raiz "lib\features\tickets\data\datasources\ticket_remote_datasource_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "guardar_evaluacion_mantenimiento_usecase.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\usecases\guardar_evaluacion_mantenimiento_usecase.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_bloc.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\bloc\ticket_bloc.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "injection_container.dart.respaldo") (Join-Path $raiz "lib\injection_container.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "GestionComprasPage.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\GestionComprasPage.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "despacho_ticket_bodega_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\despacho_ticket_bodega_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "disponibilidad_stock_service_test.dart.respaldo") (Join-Path $raiz "test\features\tickets\disponibilidad_stock_service_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "reservas_activas_service_test.dart.respaldo") (Join-Path $raiz "test\features\tickets\reservas_activas_service_test.dart") -Force
$n = Join-Path $raiz "lib\features\tickets\domain\services\reserva_aprobada_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\domain\usecases\sincronizar_reserva_stock_usecase.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\reserva_aprobada_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: reserva_aprobada" -ForegroundColor Green
Copy-Item (Join-Path $PSScriptRoot "evaluacion_mantenimiento_test.dart.respaldo") (Join-Path $raiz "test\evaluacion_mantenimiento_test.dart") -Force
