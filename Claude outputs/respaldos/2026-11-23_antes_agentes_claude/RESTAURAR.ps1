$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
New-Item -ItemType Directory -Force (Join-Path $raiz ".claude\skills\ciclo-gemini") | Out-Null
Copy-Item (Join-Path $PSScriptRoot "ciclo-gemini_SKILL.md.respaldo") (Join-Path $raiz ".claude\skills\ciclo-gemini\SKILL.md") -Force
Copy-Item (Join-Path $PSScriptRoot "auditoria_SKILL.md.respaldo") (Join-Path $raiz ".claude\skills\auditoria\SKILL.md") -Force
Copy-Item (Join-Path $PSScriptRoot "flujo-gemini-antigravity.md.respaldo") "$env:USERPROFILE\.claude\projects\C--Users-Aquaspot-Documents-Aquaspot-ST-aquaspot-postventa\memory\flujo-gemini-antigravity.md" -Force
foreach ($n in @(".claude\agents\scout.md", ".claude\agents\capataz.md", ".claude\agents\obrero.md", ".claude\skills\ciclo-agentes")) {
  $p = Join-Path $raiz $n
  if (Test-Path $p) { Remove-Item $p -Recurse -Force }
}
Write-Host "Restauración completa: agentes_claude" -ForegroundColor Green
