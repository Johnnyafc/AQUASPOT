$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: nombres_historial
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "ticket_enums.dart.respaldo") (Join-Path $raiz "lib\core\enum\ticket_enums.dart") -Force
Write-Host "Restauración completa: nombres_historial" -ForegroundColor Green
