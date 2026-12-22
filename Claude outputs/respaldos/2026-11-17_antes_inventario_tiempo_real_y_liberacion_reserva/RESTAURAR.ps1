$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: inventario_tiempo_real_y_liberacion_reserva
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "inventario_repository.dart.respaldo") (Join-Path $raiz "lib\features\inventario\domain\repositories\inventario_repository.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "inventario_repository_impl.dart.respaldo") (Join-Path $raiz "lib\features\inventario\data\repositories\inventario_repository_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "inventario_bloc.dart.respaldo") (Join-Path $raiz "lib\features\inventario\presentation\bloc\inventario_bloc.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "inventario_event.dart.respaldo") (Join-Path $raiz "lib\features\inventario\presentation\bloc\inventario_event.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "injection_container.dart.respaldo") (Join-Path $raiz "lib\injection_container.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_remote_datasource.dart.respaldo") (Join-Path $raiz "lib\features\tickets\data\datasources\ticket_remote_datasource.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_remote_datasource_impl.dart.respaldo") (Join-Path $raiz "lib\features\tickets\data\datasources\ticket_remote_datasource_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_repository_impl.dart.respaldo") (Join-Path $raiz "lib\features\tickets\data\repositories\ticket_repository_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_repository.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\repositories\ticket_repository.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_bloc.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\bloc\ticket_bloc.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "validacion_bodega_compras_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\validacion_bodega_compras_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "despacho_ticket_bodega_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\despacho_ticket_bodega_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "BandejaTrabajosPage.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\BandejaTrabajosPage.dart") -Force
$n = Join-Path $raiz "lib\features\inventario\domain\usecases\escuchar_stock_inventario_usecase.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\features\inventario\inventario_bloc_tiempo_real_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: inventario_tiempo_real_y_liberacion_reserva" -ForegroundColor Green
