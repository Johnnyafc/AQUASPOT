# Devuelve los 4 archivos a como estaban antes de "Generación de solicitud de materiales".
# Los archivos NUEVOS (carpeta lib/features/solicitud_materiales y su test) hay que borrarlos a mano.
$raiz = Resolve-Path (Join-Path $PSScriptRoot '..\..\..')
Get-ChildItem $PSScriptRoot -Recurse -Filter *.respaldo | ForEach-Object {
  $rel = $_.FullName.Substring($PSScriptRoot.Length + 1) -replace '\.respaldo$',''
  Copy-Item $_.FullName (Join-Path $raiz $rel) -Force
  Write-Host "Restaurado $rel"
}
