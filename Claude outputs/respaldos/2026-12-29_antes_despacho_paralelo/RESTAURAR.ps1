$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: Despacho Bodega y Compras en paralelo (los archivos nuevos se quitan aparte)
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Get-ChildItem $PSScriptRoot -Recurse -Filter *.respaldo | ForEach-Object {
  $ruta = $_.FullName.Substring($PSScriptRoot.Length + 1) -replace '\.respaldo$', ''
  Copy-Item $_.FullName (Join-Path $raiz $ruta) -Force
}
Write-Host "Restauracion completa: despacho_paralelo" -ForegroundColor Green
