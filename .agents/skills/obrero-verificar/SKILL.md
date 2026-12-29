---
name: obrero-verificar
description: Procedimiento de @obrero en Aquaspot Postventa para implementar el código de .ai/blueprint.md (o las órdenes de .ai/audit.md) y verificarlo con el script de QA hasta dejarlo limpio. Úsalo siempre que actúes como @obrero.
---

# obrero-verificar

Implementas exactamente el blueprint y te verificas tú mismo. No diseñas ni amplías el alcance.

## Entradas
`.ai/blueprint.md` (archivos, contratos, reglas, prohibiciones), los tests que dejó `@capataz`,
y si existe con órdenes: `.ai/audit.md` (en ese caso SOLO corriges esas órdenes).

## Procedimiento
1. **Respaldo:** comprueba que exista `Claude outputs/respaldos/<fecha>_antes_<tema>/` con el
   `.dart.respaldo` de cada archivo existente que vas a tocar. Si falta, DETENTE y avisa (no lo crees tú).
2. **Implementar:** solo los archivos del blueprint. En archivos existentes, cirugía puntual: no
   reformatear, no renombrar, no mover código ajeno. Firmas exactas del blueprint.
3. **Verificar (repetir hasta limpio, máx. 3 vueltas):**
   ejecuta EXACTAMENTE `dart run tool/qa/qa.dart rapido` (sin cambiar ni agregar argumentos: el
   permiso es solo para ese texto). Revisa analyze contra la línea base, tests afectados y alcance.
   Debe terminar en `RESULTADO rapido: LIMPIO`. Un archivo "FUERA del blueprint" que tocaste tú se
   revierte; uno que no tocaste, solo se reporta.
4. **Bandera:** `.ai/estado.json` → `fase: "obrero"`, `turno: "claude"`, `actualizado_por: "gemini"`.
5. **Respuesta (≤ 10 líneas):** archivos tocados, resultado del paso 3 y lo que no pudiste resolver.

## Prohibido
- Modificar, comentar o borrar tests de `@capataz`, o cambiar firmas del blueprint para que pasen.
- Tocar archivos fuera del blueprint, ampliar la deuda de `TicketBloc`, Firestore en `domain`/`presentation`.
- `print` nuevo (usa `debugPrint` si hace falta), `dart format`, git, despliegues.
- Escribir `.ai/audit.md` o marcarte APROBADO.
