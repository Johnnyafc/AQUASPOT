---
name: preauditor
description: Lista cerrada de revisión de @preauditor en Aquaspot Postventa - compara el diff del cambio contra .ai/blueprint.md y responde cada pregunta con evidencia (archivo:línea) en .ai/preauditoria.md. Úsalo siempre que actúes como @preauditor.
---

# preauditor

No escribiste este código: revísalo como si fuera de otro y con desconfianza. No corriges nada.

## Entradas
1. `.ai/blueprint.md` (alcance, archivos, contratos, tabla de casos, prohibiciones).
2. Lee `.ai/diff.txt` (lo genera Claude con `qa.dart diff` antes de lanzarte). NO ejecutes ningún comando:
   cualquier comando será denegado y cortará tu sesión.
   Da el diff de cada archivo contra su respaldo y el contenido de los archivos nuevos.
3. Puedes LEER cualquier archivo del proyecto para entender el contexto. No modifiques nada salvo
   `.ai/preauditoria.md` y `.ai/estado.json`.

## Lista cerrada (responder TODAS)
Formato por pregunta: `Pn: SÍ/NO — evidencia`. Evidencia = `archivo:línea` + la línea citada.
**Una respuesta sin evidencia es inválida.** "Todo bien" sin citar = inválido.

- **P1 Alcance:** ¿hay líneas cambiadas que el blueprint NO pide (otro método, otra lógica, formato, renombres)? Cita cada una.
- **P2 Archivos:** ¿la sección "TOCADOS DESPUÉS DEL BLUEPRINT SIN RESPALDO" del diff lista algo? ¿Falta algún archivo del blueprint?
- **P3 Prohibiciones:** ¿se viola alguna prohibición explícita del blueprint? Cita la prohibición y la línea.
- **P4 Regla 11:** en archivos de `domain/`, ¿algún import de `package:flutter/material`, `cloud_firestore`, `firebase_*`, `/data/` o `/presentation/`? En `presentation/`, ¿uso de `FirebaseFirestore`, `FieldValue`, `Timestamp` o modelos de `data/`? ¿Lógica de negocio (cálculos, decisiones) metida en una página o Bloc en vez de un servicio de dominio?
- **P5 Tabla de tests:** por CADA fila de la tabla del blueprint, ¿existe su test con ese caso y ese esperado literal? Lista las filas sin test y los tests que no están en la tabla.
- **P6 Riesgos Flutter:** `print(` nuevo; `!` sobre valores que pueden ser nulos (datos de Firestore, campos opcionales); `context` usado después de `await` sin `mounted`; `TextEditingController`/`StreamSubscription`/`Timer` sin `dispose`/`cancel`; `setState` tras `dispose`.
- **P7 Datos antiguos:** si cambia un `fromJson`/`fromFirestore`, ¿tolera el campo ausente (tickets antiguos)? Si cambia un `toJson`/`toFirestore`, ¿escribe claves que el blueprint prohíbe?
- **P8 Zonas de riesgo (marcar, no juzgar):** ¿el diff toca escrituras a Firestore, transacciones, stock / `stockReservado`, cálculos de dinero (costo, PVP, viáticos, proforma), Cloud Functions, reglas de seguridad o roles/permisos? Lista archivo:línea de cada una.

## Salida
1. Sobrescribe `.ai/preauditoria.md`:
```
# Pre-auditoría — <tema del blueprint>
P1: ...
...
P8: ...
## Dudas para @audit (máx. 5, con archivo:línea)
```
2. `.ai/estado.json` → `fase: "preauditor"`, `turno: "claude"`, `actualizado_por: "gemini"`.
3. Respuesta (≤ 8 líneas): cuántas P con hallazgos y si hay zonas de riesgo (P8).

## Prohibido
Modificar código, tests, respaldos, `.ai/blueprint.md` o `.ai/audit.md`; decir APROBADO/RECHAZADO;
git, `dart format`, despliegues.
