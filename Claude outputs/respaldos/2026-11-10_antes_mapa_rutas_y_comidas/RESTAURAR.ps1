# Restaura el estado previo a "Modulo mapa_rutas y sincronizacion dinamica de comidas".
# Tambien borra los archivos NUEVOS creados en este cambio.
# Uso (desde la raiz del proyecto aquaspot_postventa):
#   powershell -ExecutionPolicy Bypass -File "Claude outputs/respaldos/2026-11-10_antes_mapa_rutas_y_comidas/RESTAURAR.ps1"
$ErrorActionPreference = 'Stop'
$origen = Split-Path -Parent $MyInvocation.MyCommand.Path
$raiz = (Resolve-Path (Join-Path $origen '..\..\..')).Path
Get-ChildItem -Path $origen -Recurse -File -Filter '*.respaldo' | ForEach-Object {
  $rel = $_.FullName.Substring($origen.Length + 1) -replace '\.respaldo$', ''
  Copy-Item $_.FullName (Join-Path $raiz $rel) -Force
  Write-Host "Restaurado: $rel"
}
$nuevos = @(
  'lib\core\mapa_rutas\domain\entities\ruta_calculada_entity.dart',
  'lib\core\mapa_rutas\domain\services\calculador_peajes_ruta_service.dart',
  'lib\core\mapa_rutas\data\services\osrm_ruta_service.dart',
  'lib\core\mapa_rutas\presentation\dialogs\selector_ubicacion_ruta_dialog.dart',
  'test\core\mapa_rutas\calculador_peajes_ruta_service_test.dart'
)
foreach ($n in $nuevos) {
  $p = Join-Path $raiz $n
  if (Test-Path $p) { Remove-Item $p -Force; Write-Host "Borrado (nuevo): $n" }
}
Write-Host "Listo. Vuelva a compilar o ejecutar flutter pub get."
