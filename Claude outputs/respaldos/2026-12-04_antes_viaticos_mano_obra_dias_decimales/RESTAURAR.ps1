# Devuelve los archivos a como estaban antes de "mano de obra x técnicos + días con decimales".
$raiz = Resolve-Path (Join-Path $PSScriptRoot '..\..\..')
Get-ChildItem $PSScriptRoot -Recurse -Filter *.respaldo | ForEach-Object {
  $rel = $_.FullName.Substring($PSScriptRoot.Length + 1) -replace '\.respaldo$',''
  Copy-Item $_.FullName (Join-Path $raiz $rel) -Force
  Write-Host "Restaurado $rel"
}
