$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: guardado seguro de Proceso de Trabajo (los archivos nuevos se quitan aparte)
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Get-ChildItem $PSScriptRoot -Recurse -Filter *.respaldo | ForEach-Object {
  $ruta = $_.FullName.Substring($PSScriptRoot.Length + 1) -replace '\.respaldo$', ''
  Copy-Item $_.FullName (Join-Path $raiz $ruta) -Force
}
Write-Host "Restauracion completa: taller_en_transaccion" -ForegroundColor Green
