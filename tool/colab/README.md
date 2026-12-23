# Colab Facturación: Proforma / OV / Factura por Ticket

Notebook para auditar y consolidar el flujo de facturación por ticket en `facturacion_tickets`.

## Instrucciones en Google Colab

1. **Abrir el notebook:**
   - Abre `facturacion_colab.ipynb` en [Google Colab](https://colab.research.google.com/).

2. **Ejecutar todo el notebook:**
   - En el menú superior de Colab, selecciona **Entorno de ejecución → Ejecutar todo** (o presiona `Ctrl + F9`).

3. **Paso a paso de las celdas:**
   - **Celda 1 & 2:** Instala dependencias (`firebase-admin`, `requests`, `pymupdf`).
   - **Celda 3:** Pide subir `facturacion_parser.py`, `facturacion_colab.py` y el JSON de cuenta de servicio (`service_account`).
     > *NUNCA guardes ni subas credenciales al repositorio.*
   - **Celda 4:** Configura parámetros y procesa:
     - `MODO_PRUEBA = True` (simulación) o `False` (guarda en `facturacion_tickets`).
     - `LIMITE_TICKETS = 20` (o `None` para todos).
