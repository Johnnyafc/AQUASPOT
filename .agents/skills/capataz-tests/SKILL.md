---
name: capataz-tests
description: Procedimiento de @capataz en Aquaspot Postventa para crear contratos y tests a partir de la tabla de casos de .ai/blueprint.md usando plantillas fijas. Úsalo siempre que actúes como @capataz.
---

# capataz-tests

Ejecutas, no diseñas. Todo sale de `.ai/blueprint.md`. Plantillas en `plantillas/` de esta carpeta.

## Entrada obligatoria
La sección de tests del blueprint es una **tabla de casos**:
`| Test | Plantilla | Clase / método | Caso | Entrada | Esperado |`
Si no hay tabla, o una fila es ambigua: **DETENTE**, no inventes, y repórtalo en tu respuesta.

## Procedimiento
1. **Respaldo:** NO lo haces tú. Lo deja hecho Claude antes de lanzarte
   (`Claude outputs/respaldos/<fecha>_antes_<tema>/`). Si no existe, DETENTE y avisa.
2. **Contratos:** crea solo los que el blueprint pida, con la firma exacta. Si un servicio de dominio
   aún no existe, créalo con esas firmas y cuerpo `throw UnimplementedError();` para que los tests compilen y fallen.
3. **Tests:** por cada fila, toma la plantilla indicada, cópiala al archivo de la columna "Test" y rellena
   las marcas `{{...}}` con los datos de la fila. Una fila = un `test()`. Filas del mismo método van en
   el mismo `group()`. Si el archivo ya existe, agrega el `test()` sin tocar los demás.
4. **Verificar:** ejecuta EXACTAMENTE `dart run tool/qa/qa.dart tests --afectados` (sin cambiar
   ni agregar argumentos: el permiso es solo para ese texto). Los tests pueden FALLAR (aún no hay
   implementación) pero deben COMPILAR: un "(carga) error de compilación" es tuyo y lo corriges.
5. **Bandera:** en `.ai/estado.json` pon `fase: "capataz"`, `turno: "claude"`, `actualizado_por: "gemini"`.
6. **Respuesta (≤ 10 líneas):** archivos creados, número de casos y resultado de `flutter test`.

## Prohibido
- Inventar casos, o cambiar entradas o esperados de la tabla.
- Tocar código de producción salvo los contratos del paso 2.
- Hacer respaldos o `RESTAURAR.ps1`.
- Llamar a Firebase real (fakes: `implements <Interfaz>` + `noSuchMethod`).
- git, `dart format`, despliegues, escribir `.ai/audit.md`.

## Plantillas disponibles
| Plantilla | Para |
|---|---|
| `servicio_dominio_test.tpl` | Servicios de dominio con reglas puras (las 10 reglas están dentro del archivo) |
| `modelo_json_test.tpl` | Modelos `fromJson`/`toJson`: completo, ticket antiguo sin el campo, claves que escribe `toJson` |
| `fake_repositorio.tpl` | Fakes `implements <Interfaz>` + `noSuchMethod` dentro del archivo de test |
| `seccion_widget_test.tpl` | Secciones, diálogos y widgets: 360×800 / 1440×900, `find.text`, validación de `Form` |
| `rafaga_eventos_test.tpl` | Ráfagas de eventos y cierre abrupto — SOLO si el blueprint lo pide |

Cada plantilla trae sus REGLAS en el bloque de comentarios inicial: cúmplelas y NO copies ese bloque al test.
