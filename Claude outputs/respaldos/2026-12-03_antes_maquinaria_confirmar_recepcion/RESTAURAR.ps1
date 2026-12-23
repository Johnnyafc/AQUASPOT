$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: maquinaria_confirmar_recepcion
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "confirmacion_recepcion.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\entities\confirmacion_recepcion.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "movimiento_maquinaria_model.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\data\models\movimiento_maquinaria_model.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "confirmar_recepcion_usecase.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\usecases\confirmar_recepcion_usecase.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "listar_recepciones_pendientes_usecase.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\domain\usecases\listar_recepciones_pendientes_usecase.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "confirmar_recepcion_cubit.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\cubit\confirmar_recepcion_cubit.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "confirmar_recepcion_page.dart.respaldo") (Join-Path $raiz "lib\features\maquinaria\presentation\pages\confirmar_recepcion_page.dart") -Force
Write-Host "Restauración completa: maquinaria_confirmar_recepcion" -ForegroundColor Green
