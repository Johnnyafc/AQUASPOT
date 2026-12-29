$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: encender el acta en el servidor
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Get-ChildItem $PSScriptRoot -Recurse -Filter *.respaldo | ForEach-Object {
  $ruta = $_.FullName.Substring($PSScriptRoot.Length + 1) -replace '\.respaldo$', ''
  Copy-Item $_.FullName (Join-Path $raiz $ruta) -Force
}
Write-Host "Restauracion completa: encender_acta" -ForegroundColor Green
