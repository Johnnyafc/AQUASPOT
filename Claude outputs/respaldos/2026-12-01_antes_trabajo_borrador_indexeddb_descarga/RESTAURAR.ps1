$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: trabajo_borrador_indexeddb_descarga
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "subir_evidencia_trabajo_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\subir_evidencia_trabajo_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_repository.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\repositories\ticket_repository.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_remote_datasource.dart.respaldo") (Join-Path $raiz "lib\features\tickets\data\datasources\ticket_remote_datasource.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_remote_datasource_impl.dart.respaldo") (Join-Path $raiz "lib\features\tickets\data\datasources\ticket_remote_datasource_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_repository_impl.dart.respaldo") (Join-Path $raiz "lib\features\tickets\data\repositories\ticket_repository_impl.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "injection_container.dart.respaldo") (Join-Path $raiz "lib\injection_container.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "borrador_mantenimiento_service.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\services\borrador_mantenimiento_service.dart") -Force
$n = Join-Path $raiz "lib\features\tickets\domain\services\borrador_trabajo_service.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\features\tickets\domain\usecases\obtener_ticket_por_id_usecase.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\core\utils\descargador_archivos.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\core\utils\descargador_archivos_stub.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "lib\core\utils\descargador_archivos_web.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\borrador_trabajo_service_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
$n = Join-Path $raiz "test\obtener_ticket_por_id_usecase_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: trabajo_borrador_indexeddb_descarga" -ForegroundColor Green
