$ErrorActionPreference = 'Stop'
# Restaura el estado previo a: reporte_semanal_valor_total_iva_v8
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")
Copy-Item (Join-Path $PSScriptRoot "reporte_semanal_service.dart.respaldo") (Join-Path $raiz "lib\features\reportes\domain\services\reporte_semanal_service.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "generador_pdf_reporte_semanal.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\services\generador_pdf_reporte_semanal.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "tabla_pendientes_facturar_widget.dart.respaldo") (Join-Path $raiz "lib\features\reportes\presentation\widgets\tabla_pendientes_facturar_widget.dart") -Force
Copy-Item (Join-Path $PSScriptRoot "facturacion_colab.py.respaldo") (Join-Path $raiz "tool\colab\facturacion_colab.py") -Force
Write-Host "Restauración completa: reporte_semanal_valor_total_iva_v8" -ForegroundColor Green
