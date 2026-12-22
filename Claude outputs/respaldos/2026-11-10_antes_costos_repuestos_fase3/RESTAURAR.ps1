# Restaura el estado previo a "Costos de repuestos (Fase 3) + buscador de bodega + alta de sector/camaronera + PDF cosechadora".
# Tambien borra los archivos NUEVOS creados en este cambio.
# Uso (desde la raiz): powershell -ExecutionPolicy Bypass -File "Claude outputs/respaldos/2026-11-10_antes_costos_repuestos_fase3/RESTAURAR.ps1"
$ErrorActionPreference = 'Stop'
$origen = Split-Path -Parent $MyInvocation.MyCommand.Path
$raiz = (Resolve-Path (Join-Path $origen '..\..\..')).Path
Get-ChildItem -Path $origen -Recurse -File -Filter '*.respaldo' | ForEach-Object {
  $rel = $_.FullName.Substring($origen.Length + 1) -replace '\.respaldo$', ''
  Copy-Item $_.FullName (Join-Path $raiz $rel) -Force
  Write-Host "Restaurado: $rel"
}
$nuevos = @(
  'lib\features\catalogo\domain\services\costo_repuesto_service.dart',
  'lib\features\catalogo\presentation\widgets\buscador_inventario_dialog.dart',
  'lib\features\catalogo\presentation\widgets\editar_costo_repuesto_dialog.dart',
  'lib\features\asistencia_sitio\presentation\widgets\dialogos_alta_sector_camaronera.dart',
  'test\features\catalogo\costo_repuesto_service_test.dart',
  'test\features\catalogo\item_costos_serializacion_test.dart'
)
foreach ($n in $nuevos) {
  $p = Join-Path $raiz $n
  if (Test-Path $p) { Remove-Item $p -Force; Write-Host "Borrado (nuevo): $n" }
}
Write-Host "Listo."
