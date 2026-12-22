# Restaura el estado previo a "Fase 2: Asistencia en Sitio en Evaluacion Tecnica".
# Tambien borra los archivos NUEVOS creados en esta fase.
# Uso (desde la raiz del proyecto aquaspot_postventa):
#   powershell -ExecutionPolicy Bypass -File "Claude outputs/respaldos/2026-11-09_antes_asistencia_sitio_fase2/RESTAURAR.ps1"
$ErrorActionPreference = 'Stop'
$origen = Split-Path -Parent $MyInvocation.MyCommand.Path
$raiz = (Resolve-Path (Join-Path $origen '..\..\..')).Path
Get-ChildItem -Path $origen -Recurse -File -Filter '*.respaldo' | ForEach-Object {
  $rel = $_.FullName.Substring($origen.Length + 1) -replace '\.respaldo$', ''
  Copy-Item $_.FullName (Join-Path $raiz $rel) -Force
  Write-Host "Restaurado: $rel"
}
$nuevos = @(
  'lib\features\asistencia_sitio\domain\entities\asistencia_sitio_evaluacion_entity.dart',
  'lib\features\asistencia_sitio\domain\services\calculo_asistencia_sitio_service.dart',
  'lib\features\asistencia_sitio\data\models\asistencia_sitio_evaluacion_model.dart',
  'lib\features\asistencia_sitio\presentation\cubit\asistencia_sitio_evaluacion_cubit.dart',
  'lib\features\asistencia_sitio\presentation\widgets\seccion_asistencia_sitio_widget.dart',
  'test\features\asistencia_sitio\domain\services\calculo_asistencia_sitio_service_test.dart'
)
foreach ($n in $nuevos) {
  $p = Join-Path $raiz $n
  if (Test-Path $p) { Remove-Item $p -Force; Write-Host "Borrado (nuevo): $n" }
}
Write-Host "Listo. Vuelva a compilar."
