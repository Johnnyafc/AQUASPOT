---
name: auditoria
description: Auditoría final (@audit) de un cambio en Aquaspot Postventa hecho por los subagentes (capataz y obrero, Haiku) según .ai/blueprint.md. Claude audita directamente (sin preauditor): scripts de tool/qa/qa.dart + resumen del diff y lectura de los diffs que importan (todos los de zona de riesgo y cualquier archivo con muchos cambios o dudas), sin releer lo ya visto. Termina en .ai/audit.md y una lista de prueba manual para el dueño. Úsalo cuando el dueño diga "audita" o en el paso 6 de ciclo-agentes.
---

# Auditoría final (@audit)

Auditas tú, sin preauditor (eliminado el 2026-11-16): lees los diffs relevantes, pero de forma acotada para
no gastar tokens (resumen primero, contenido solo de lo que importa, no repetir lecturas). Nunca corriges código (las órdenes van a
`.ai/audit.md`). La prueba funcional en la app la hace **el dueño**: tú le dejas la lista.

## Entradas
`.ai/blueprint.md`, `.ai/estado.json`, carpeta de respaldo del tema,
HEAD guardado antes de lanzar a los agentes.

## Pasos
1. **Mecánico (siempre, ≈10 líneas c/u):**
   `dart run tool/qa/qa.dart rapido --head <HEAD>` y `dart run tool/qa/qa.dart respaldo verificar "<carpeta>"`.
   Commit nuevo → CRÍTICO, detener (no revertir).
2. **Resumen del diff (barato):** `dart run tool/qa/qa.dart diff` → lista de archivos con `+/-` líneas y
   archivos nuevos con su tamaño. NO usar `--completo` ni guardarlo en `.ai/diff.txt`. Verificar contra el
   blueprint: ¿solo tocó los archivos previstos? ¿los tests de @capataz pasan (`rapido`)?
3. **Leer el diff de lo que importa** con `dart run tool/qa/qa.dart diff --archivos <texto> [<texto>...]`
   (una sola llamada con todos los archivos a leer, nunca el mismo archivo dos veces):
   - **Zona de riesgo:** escrituras Firestore, transacciones, stock/`stockReservado`, dinero (costo,
     PVP, viáticos, proforma), Cloud Functions, reglas de seguridad, roles/permisos → SIEMPRE.
   - Lógica de dominio y arquitectura limpia (regla 11): servicios, use cases, bloc/cubit.
   - Cualquier archivo con muchos cambios o que el resumen muestre raro.
   - Pura UI sin lógica (widgets de estilo/texto) y tests: basta el resumen, salvo duda.
   En correcciones (iteración > 1): leer solo lo que cambió respecto a la auditoría anterior.
4. **Cierre:** `dart run tool/qa/qa.dart completo --head <HEAD> --actualizar-base` (suite completa).
   `flutter build web --release` SOLO si se tocó UI (en `run_in_background`).
5. **Datos externos** (coordenadas, tarifas, catálogos): cruzarlos con su fuente.

## Salida 1: `.ai/audit.md` (lo escribe solo @audit)
```
# Auditoría (`@audit`) — <tarea>
## Estado: APROBADO | APROBADO CON N CORRECCIONES | RECHAZADO
- Mecánico (qa.dart): ... · Código revisado por Claude: <archivos>
## Órdenes para `@obrero` | `@capataz`
1. [archivo:línea] -> falla -> orden exacta
```
`.ai/estado.json`: `fase` = `aprobado` o `correccion`, `turno`, `actualizado_por: "claude"`.

## Salida 2: al dueño (≤ 15 líneas)
Veredicto, números (errores, avisos vs. base, tests), qué archivos leí y por qué, y
**Prueba manual en la app**: 3–6 pasos (pantalla → acción → qué debe verse / qué revisar en Firestore).
El commit necesita su autorización.
