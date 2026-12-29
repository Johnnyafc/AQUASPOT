Write-Host "Restaurando archivos al estado previo a costo_unitario_inventario..." -ForegroundColor Yellow
Copy-Item "$PSScriptRoot\item_inventario_entity.dart.respaldo" "lib/features/inventario/domain/entities/item_inventario_entity.dart" -Force
Copy-Item "$PSScriptRoot\item_inventario_model.dart.respaldo" "lib/features/inventario/data/models/item_inventario_model.dart" -Force
Copy-Item "$PSScriptRoot\editar_actividad_dialog.dart.respaldo" "lib/features/catalogo/presentation/widgets/editar_actividad_dialog.dart" -Force
Copy-Item "$PSScriptRoot\evaluacion_tecnica_page.dart.respaldo" "lib/features/tickets/presentation/pages/evaluacion_tecnica_page.dart" -Force
Copy-Item "$PSScriptRoot\ticket_bloc.dart.respaldo" "lib/features/tickets/presentation/bloc/ticket_bloc.dart" -Force
Copy-Item "$PSScriptRoot\ticket_remote_datasource_impl.dart.respaldo" "lib/features/tickets/data/datasources/ticket_remote_datasource_impl.dart" -Force

if (Test-Path "lib/features/tickets/domain/services/costo_desde_inventario_service.dart") {
    Remove-Item "lib/features/tickets/domain/services/costo_desde_inventario_service.dart" -Force
}
if (Test-Path "test/features/tickets/costo_desde_inventario_service_test.dart") {
    Remove-Item "test/features/tickets/costo_desde_inventario_service_test.dart" -Force
}
Write-Host "Restauración completa." -ForegroundColor Green
