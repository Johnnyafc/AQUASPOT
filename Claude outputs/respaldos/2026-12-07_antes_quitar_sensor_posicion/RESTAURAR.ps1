$r = $PSScriptRoot
Get-ChildItem $r -Recurse -Filter *.respaldo | ForEach-Object { $rel = $_.FullName.Substring($r.Length+1) -replace "\.respaldo$",""; Copy-Item $_.FullName (Join-Path (Resolve-Path "$r\..\..\..").Path $rel) -Force }
