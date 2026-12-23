$files = @(
  "lib\features\tickets\domain\entities\actividad_registrada_entity.dart",
  "lib\features\tickets\data\models\actividad_registrada_model.dart",
  "lib\features\tickets\presentation\bloc\ticket_bloc.dart",
  "lib\features\tickets\presentation\services\generador_excel_evaluacion.dart",
  "lib\features\tickets\presentation\pages\evaluacion_tecnica_page.dart",
  "lib\features\tickets\presentation\pages\revision_evaluacion_tecnica_page.dart",
  "lib\features\tickets\presentation\pages\GenerarCotizacionPage.dart"
)

foreach ($f in $files) {
  $respaldo = Join-Path $PSScriptRoot ($f + ".respaldo")
  if (Test-Path $respaldo) {
    Copy-Item -Path $respaldo -Destination (Join-Path (Get-Location) $f) -Force
    Write-Host "Restaurado: $f"
  } else {
    Write-Warning "No encontrado: $respaldo"
  }
}
