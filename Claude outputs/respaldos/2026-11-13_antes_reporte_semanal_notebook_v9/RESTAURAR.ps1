$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: reporte_semanal_notebook_v9
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "facturacion_colab.py.respaldo") (Join-Path $raiz "tool\colab\facturacion_colab.py") -Force
Write-Host "Restauración completa: reporte_semanal_notebook_v9" -ForegroundColor Green
