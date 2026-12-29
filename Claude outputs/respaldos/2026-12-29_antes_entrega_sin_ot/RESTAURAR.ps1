$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: quitar las OT de Entrega
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Get-ChildItem $PSScriptRoot -Recurse -Filter *.respaldo | ForEach-Object {
  $ruta = $_.FullName.Substring($PSScriptRoot.Length + 1) -replace '\.respaldo$', ''
  Copy-Item $_.FullName (Join-Path $raiz $ruta) -Force
}
Write-Host "Restauracion completa: entrega_sin_ot" -ForegroundColor Green
