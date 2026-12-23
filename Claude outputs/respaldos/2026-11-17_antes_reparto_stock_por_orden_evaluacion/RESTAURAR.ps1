$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: reparto_stock_por_orden_evaluacion
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "disponibilidad_stock_service.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\services\disponibilidad_stock_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "disponibilidad_stock_service_test.dart.respaldo") (Join-Path $raiz "test\features\tickets\disponibilidad_stock_service_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_remote_datasource.dart.respaldo") (Join-Path $raiz "lib\features\tickets\data\datasources\ticket_remote_datasource.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_remote_datasource_impl.dart.respaldo") (Join-Path $raiz "lib\features\tickets\data\datasources\ticket_remote_datasource_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_repository_impl.dart.respaldo") (Join-Path $raiz "lib\features\tickets\data\repositories\ticket_repository_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_repository.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\repositories\ticket_repository.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "injection_container.dart.respaldo") (Join-Path $raiz "lib\injection_container.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "main.dart.respaldo") (Join-Path $raiz "lib\main.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "GestionComprasPage.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\GestionComprasPage.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "validacion_bodega_compras_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\validacion_bodega_compras_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "despacho_ticket_bodega_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\despacho_ticket_bodega_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "BandejaTrabajosPage.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\BandejaTrabajosPage.dart") -Force
$n = Join-Path $raiz "lib\features\tickets\domain\entities\reserva_ticket_entity.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\domain\services\reservas_activas_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\domain\usecases\escuchar_reservas_activas_usecase.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\presentation\bloc\reservas_stock_cubit.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\reservas_activas_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\tickets\reservas_stock_cubit_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: reparto_stock_por_orden_evaluacion" -ForegroundColor Green
