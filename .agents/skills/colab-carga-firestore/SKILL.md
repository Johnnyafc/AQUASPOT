---
name: colab-carga-firestore
description: Procedimiento y plantillas para crear scripts de Google Colab que suben o actualizan datos en Firestore de Aquaspot Postventa (desde Excel, PDF, CSV o APIs). Úsalo cuando el blueprint pida un script de carga/sincronización a Firestore, actúes como @capataz o @obrero.
---

# colab-carga-firestore

Ejemplo REAL ya aprobado (cópialo como base): `tool/colab/facturacion_parser.py`, `tool/colab/facturacion_colab.py`,
`tool/colab/facturacion_colab.ipynb`, `tool/colab/tests/`. Copia del notebook en `plantillas/ejemplo_facturacion.ipynb`.

## Estructura obligatoria (carpeta `tool/colab/` salvo que el blueprint diga otra)
| Archivo | Contenido | Reglas |
|---|---|---|
| `<tema>_parser.py` | Lógica PURA: leer/transformar datos (texto, filas, montos, fechas) | Solo stdlib. Sin red, sin Firebase, sin archivos. Campo no encontrado → `None`, nunca excepción. Tests pytest. |
| `<tema>_colab.py` | Habla con Firebase: lee, decide y escribe | Constantes arriba: `MODO_PRUEBA = True`, `RUTA_CREDENCIALES`, `LIMITE = None`, `VERSION_PARSER`. Función `main()`. Importa el parser con `try: from tool.colab.<tema>_parser ... except ImportError: from <tema>_parser ...` |
| `<tema>_colab.ipynb` | Notebook que se abre en Colab y se ejecuta con "Ejecutar todo" | 4 celdas: (1) markdown con pasos, (2) `!pip install -q ...`, (3) `files.upload()` de los `.py` + JSON de credenciales, detectando el JSON por `"type": "service_account"` y avisando qué falta, (4) variables editables `MODO_PRUEBA = True`, `LIMITE = 20` → asignarlas al módulo, `RUTA_CREDENCIALES = ruta_cred`, `fc.main()` |
| `README.md` | Cómo correrlo (≤ 30 líneas) | "Abrir el notebook en Colab → Ejecutar todo". Nunca `!python script.py` (en un subproceso `files.upload()` no funciona). |
| `tests/test_<tema>_parser.py` + `tests/fixtures/` | Un test por fila de la tabla del blueprint | Fixtures con datos REALES de ejemplo (texto extraído con la misma librería que usará el Colab). |

## Reglas fijas (NO negociables)
1. **Credenciales:** solo se suben en Colab con `files.upload()`. Nunca en archivos, nunca en el repositorio, nunca impresas.
2. **Modo prueba por defecto:** `MODO_PRUEBA = True` no escribe nada; imprime lo que haría. Primera corrida con `LIMITE`.
3. **Nunca escribir en `tickets`** (dispara la Cloud Function `orquestadorNotificacionesTicket` → correos a clientes).
   Escribir solo en la colección que diga el blueprint. Si hay que actualizar una colección existente (p. ej.
   `inventario_bodega`), usar `set(..., merge=True)` o `update` SOLO con los campos indicados.
4. **Repetible (idempotente):** id del documento derivado de los datos (código, número, id del ticket). Guardar
   `hash_fuentes` (sha256 de las fuentes ordenadas + `VERSION_PARSER`) y saltar si no cambió.
5. **Si falla una descarga/lectura de un documento:** registrar en `errores` y guardar `hash_fuentes: None` para que
   se reintente en la próxima corrida. Un error NUNCA corta el recorrido (try/except por documento).
6. **Red:** `requests.get(url, timeout=60)` + `raise_for_status()`; abrir archivos con `with`.
7. **Montos:** coma decimal (`1.234,56` → 1234.56), SIN IVA salvo que el blueprint diga otra cosa; un monto solo es
   un token con formato de dinero (`\d{1,3}(?:\.\d{3})*,\d{2}`).
8. **Escrituras en lote:** si son > 50 documentos, usar `batch` (máx. 400 por commit).
9. **Resumen final:** leídos, saltados, escritos (o "se escribirían"), conteo por estado/categoría y errores (máx. 30).
10. **Regla de Firestore:** la colección nueva solo se lee desde la app (supervisor/admin) y `allow write: if false`
    (el Colab usa cuenta de servicio). El blueprint la incluye para que el dueño la agregue.

## Verificación
`python -m pytest tool/colab -q` (único comando permitido). El script de Colab NO se ejecuta localmente.

## Prohibido
Credenciales en archivos; escribir en `tickets`; borrar documentos o colecciones; dependencias fuera de las del
blueprint; tocar `lib/`, `test/` (Dart) o `functions/`; git; escribir `.ai/audit.md`.
