$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: check_liberacion
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "lib\features\tickets\domain\entities\ticket_entity.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\entities\ticket_entity.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "lib\features\tickets\data\models\ticket_model.dart.respaldo") (Join-Path $raiz "lib\features\tickets\data\models\ticket_model.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "lib\features\tickets\domain\services\documentos_ticket_service.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\services\documentos_ticket_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "lib\features\tickets\data\datasources\ticket_remote_datasource_impl.dart.respaldo") (Join-Path $raiz "lib\features\tickets\data\datasources\ticket_remote_datasource_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "lib\features\tickets\domain\repositories\ticket_repository.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\repositories\ticket_repository.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "lib\features\tickets\data\repositories\ticket_repository_impl.dart.respaldo") (Join-Path $raiz "lib\features\tickets\data\repositories\ticket_repository_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "lib\features\tickets\presentation\bloc\ticket_bloc.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\bloc\ticket_bloc.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "lib\features\tickets\presentation\bloc\ticket_event.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\bloc\ticket_event.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "lib\features\tickets\presentation\pages\BandejaTrabajosPage.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\BandejaTrabajosPage.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "lib\features\tickets\presentation\pages\subir_evidencia_trabajo_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\subir_evidencia_trabajo_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "lib\features\tickets\presentation\pages\biblioteca_documentos_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\biblioteca_documentos_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "lib\injection_container.dart.respaldo") (Join-Path $raiz "lib\injection_container.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "test\documentos_ticket_test.dart.respaldo") (Join-Path $raiz "test\documentos_ticket_test.dart") -Force
foreach ($r in @("lib\features\tickets\domain\usecases\subir_check_liberacion_usecase.dart", "lib\features\tickets\presentation\widgets\check_liberacion_widget.dart", "test\check_liberacion_test.dart")) {
  $n = Join-Path $raiz $r; if (Test-Path $n) { Remove-Item $n -Force }
}
Write-Host "Restauración completa: check_liberacion" -ForegroundColor Green
