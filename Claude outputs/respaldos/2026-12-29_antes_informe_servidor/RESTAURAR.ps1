$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: informe tecnico en el servidor y subidas juntas
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Get-ChildItem $PSScriptRoot -Recurse -Filter *.respaldo | ForEach-Object {
  $ruta = $_.FullName.Substring($PSScriptRoot.Length + 1) -replace '\.respaldo$', ''
  Copy-Item $_.FullName (Join-Path $raiz $ruta) -Force
}
# Archivos que no existian antes de este cambio
@(
  'functions/src/informe_evaluacion.ts',
  'functions/src/informe_pdf.ts',
  'functions/test/informe_evaluacion.test.js',
  'lib/features/tickets/data/models/solicitud_informe_model.dart',
  'lib/features/tickets/domain/entities/solicitud_informe_entity.dart',
  'lib/features/tickets/domain/services/informe_tecnico_service.dart',
  'lib/features/tickets/domain/usecases/solicitar_informe_servidor_usecase.dart',
  'lib/features/tickets/presentation/widgets/informe_servidor_tile.dart',
  'lib/features/tickets/presentation/widgets/pdf_servidor_dialog.dart',
  'lib/features/tickets/presentation/widgets/vista_previa_informe_widget.dart'
) | ForEach-Object {
  $archivo = Join-Path $raiz $_
  if (Test-Path $archivo) { Remove-Item $archivo -Force }
}
Write-Host "Restauracion completa: informe_servidor" -ForegroundColor Green
