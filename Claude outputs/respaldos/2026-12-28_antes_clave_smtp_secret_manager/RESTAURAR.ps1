$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: clave_smtp_secret_manager
# La clave del correo NO se guarda en el respaldo (repositorio publico): al
# restaurar hay que volver a escribirla en functions/src/index.ts.
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "index.ts.respaldo") (Join-Path $raiz "functions\src\index.ts") -Force
Write-Host "Restauración completa: clave_smtp_secret_manager" -ForegroundColor Green
