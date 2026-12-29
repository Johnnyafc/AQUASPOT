Write-Host "Restaurando confirmacion_equipo_section.dart..." -ForegroundColor Yellow
Copy-Item "$PSScriptRoot\confirmacion_equipo_section.dart.respaldo" "lib/features/tickets/presentation/widgets/sections/confirmacion_equipo_section.dart" -Force

if (Test-Path "test/features/tickets/horometro_reparacion_section_test.dart") {
    Remove-Item "test/features/tickets/horometro_reparacion_section_test.dart" -Force
}
Write-Host "Restauración completa." -ForegroundColor Green
