$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: mano_de_obra_v2_proceso_trabajo
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "flujo_reportes_automaticos_service.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\services\flujo_reportes_automaticos_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "BandejaTrabajosPage.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\BandejaTrabajosPage.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "horas_hombre_dashboard_entity.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\entities\horas_hombre_dashboard_entity.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "horas_hombre_dashboard_service.dart.respaldo") (Join-Path $raiz "lib\features\tickets\domain\services\horas_hombre_dashboard_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "dashboard_state.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\bloc\dashboard_state.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "dashboard_bloc.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\bloc\dashboard_bloc.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "dashboard_tickets_page.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\pages\dashboard_tickets_page.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "seccion_mano_de_obra_widget.dart.respaldo") (Join-Path $raiz "lib\features\tickets\presentation\widgets\seccion_mano_de_obra_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "horas_hombre_dashboard_service_test.dart.respaldo") (Join-Path $raiz "test\features\tickets\horas_hombre_dashboard_service_test.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "seccion_mano_de_obra_widget_test.dart.respaldo") (Join-Path $raiz "test\features\tickets\seccion_mano_de_obra_widget_test.dart") -Force
$n = Join-Path $raiz "test\features\tickets\en_proceso_de_trabajo_test.dart"; if (Test-Path $n) { Remove-Item $n -Force }
Write-Host "Restauración completa: mano_de_obra_v2_proceso_trabajo" -ForegroundColor Green
