$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "corregir_reservas.py.respaldo") (Join-Path $raiz ".claude\skills\auditar-reservas\corregir_reservas.py") -Force
Copy-Item (Join-Path $PSScriptRoot "SKILL.md.respaldo") (Join-Path $raiz ".claude\skills\auditar-reservas\SKILL.md") -Force
Write-Host "Skill auditar-reservas restaurada" -ForegroundColor Green
