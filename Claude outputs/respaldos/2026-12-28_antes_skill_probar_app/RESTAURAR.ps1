$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: skill_probar_app
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "main.dart.respaldo") (Join-Path $raiz "lib\main.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "injection_container.dart.respaldo") (Join-Path $raiz "lib\injection_container.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "ticket_remote_datasource_impl.dart.respaldo") (Join-Path $raiz "lib\features\tickets\data\datasources\ticket_remote_datasource_impl.dart") -Force
foreach ($r in @("lib\core\services\emulador_firebase.dart", "test\core\emulador_firebase_test.dart")) {
  $n = Join-Path $raiz $r; if (Test-Path $n) { Remove-Item $n -Force }
}
$s = Join-Path $raiz ".claude\skills\probar-app"; if (Test-Path $s) { Remove-Item $s -Recurse -Force }
Write-Host "Restauración completa: skill_probar_app" -ForegroundColor Green
