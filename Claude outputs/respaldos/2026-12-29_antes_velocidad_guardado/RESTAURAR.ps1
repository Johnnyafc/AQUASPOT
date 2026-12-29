$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: leer el stock de una vez y logo pequeno en informes (ademas borrar assets/images/logo_informe.png)
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Get-ChildItem $PSScriptRoot -Recurse -Filter *.respaldo | ForEach-Object {
  $ruta = $_.FullName.Substring($PSScriptRoot.Length + 1) -replace '\.respaldo$', ''
  Copy-Item $_.FullName (Join-Path $raiz $ruta) -Force
}
Write-Host "Restauracion completa: velocidad_guardado" -ForegroundColor Green
