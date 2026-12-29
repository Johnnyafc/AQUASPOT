---
name: ciclo-agentes
description: Ciclo de agentes en Aquaspot Postventa. Claude hace @arch (blueprint) y @audit (auditoría directa) y lanza a subagentes de Claude con Haiku como @scout (contexto), @capataz (contratos y tests) y @obrero (código y correcciones), coordinándose por .ai/estado.json. Reemplaza a ciclo-gemini (Gemini ya no se usa). Úsalo cuando el dueño pida que un cambio lo hagan los agentes.
---

# Ciclo de agentes (Claude + subagentes Haiku)

Roles (desde 2026-11-23, sin Gemini):
- **Claude (esta sesión)** = `@arch` (escribe `.ai/blueprint.md`) y `@audit` (audita el diff, escribe `.ai/audit.md`).
- **Subagentes Haiku** (`.claude/agents/`): `scout` (lee y deja `.ai/context.md`), `capataz` (contratos y tests),
  `obrero` (código y correcciones). Cada uno trae sus reglas en su archivo; los procedimientos detallados siguen
  en `.agents/skills/capataz-tests/` y `.agents/skills/obrero-verificar/` (ignoran lo de Gemini).
- **Dueño** = prueba manual en la app y autoriza el commit.
Las reglas de `CLAUDE.md` siguen vigentes (plantear primero, respaldo antes de cada cambio, nunca commitear sin
autorización, nunca `git add -A`, arquitectura limpia).

## Bandera `.ai/estado.json`
Campos: `tarea`, `fase` (`libre → scout → arch → capataz → obrero → audit → correccion → aprobado`), `turno`,
`iteracion`, `max_iteraciones` (3), `actualizado_por`, `nota`. Claude la actualiza antes y después de cada paso.
Los subagentes ponen `turno: "claude"` al terminar.

## Cómo lanzar un agente
Con la herramienta **Agent**, `subagent_type: "scout" | "capataz" | "obrero"`, un prompt corto con: la tarea, qué
archivos leer (`.ai/blueprint.md`, `.ai/audit.md` si hay órdenes), la carpeta de respaldo y el recordatorio de
límite de respuesta. Cada agente corre en **primer plano** (el resultado vuelve a Claude), salvo que haya trabajo
independiente que hacer mientras tanto (entonces `run_in_background`).
- Si el agente no aparece (se acaba de crear y la sesión no lo cargó), usar `general-purpose` con `model: "haiku"` y
  pegarle el contenido de su archivo de `.claude/agents/` como instrucciones.
- Antes de lanzar a `capataz`/`obrero`: guardar el HEAD (`git log -1 --format=%h`) y `git status --short` para la
  guardia.
- **Guardia después de cada agente:** `git log -1 --format=%h` igual al guardado; `dart run tool/qa/qa.dart alcance`
  (archivos tocados dentro del blueprint). Si hay un commit nuevo o archivos fuera del blueprint → DETENER y avisar al
  dueño (no revertir por cuenta propia).
- Si un agente se corta o no termina, relanzarlo acotado a lo que falta (no repetir la misma orden). Haiku puede
  flaquear en cambios grandes de varios archivos: si el obrero falla 2 veces el mismo punto, avisar al dueño y
  proponer dividir el blueprint o subir ese paso a Sonnet (`model: "sonnet"` en la llamada).

## Pasos
1. **Scout:** `fase=scout`; lanzar `scout` con el requerimiento (deja `.ai/context.md`) o con una pregunta de
   investigación (responde hechos sin escribir). Verificar los puntos clave del contexto.
2. **Arch (Claude):** escribir `.ai/blueprint.md` (≤ 150 líneas) con rutas, contratos, reglas y la **tabla de
   casos de prueba** `| Test | Plantilla | Clase / método | Caso | Entrada | Esperado |`. Reiniciar `.ai/audit.md` en
   PENDIENTE y archivar el blueprint anterior en `.ai/archivo_<fecha>/`.
   **PAUSA** si quedan decisiones de producto abiertas o es un cambio de arquitectura: preguntar al dueño.
3. **Respaldo (Claude, antes del capataz):**
   `dart run tool/qa/qa.dart respaldo crear --tema <tema> --nuevos <nuevos...> -- <existentes...>` y
   `respaldo verificar`. Guardar el HEAD.
4. **Capataz:** `fase=capataz`; lanzar `capataz` (escribe los tests y comprueba que compilan). Guardia.
   `qa.dart` decide "afectados" por la fecha del blueprint: no editarlo durante el ciclo (notas extra, en
   archivos aparte).
5. **Obrero:** `fase=obrero`; lanzar `obrero` (código + `qa.dart rapido` hasta quedar limpio). Guardia.
6. **Audit (Claude):** `fase=audit`. Seguir el skill `auditoria` (`.claude/skills/auditoria/SKILL.md`): scripts +
   resumen del diff (`qa.dart diff`, nunca `--completo`) y lectura acotada de lo que importa (zonas de riesgo
   siempre: Firestore, transacciones, stock, dinero, Functions, reglas, roles). `qa.dart completo` al final.
   La prueba funcional la hace el dueño: entregarle la lista de prueba manual.
7. **Corrección:** si hay órdenes e `iteracion < max_iteraciones`: `fase=correccion`, `iteracion+1`, relanzar
   `obrero` (o `capataz` si es de tests) con "lee `.ai/audit.md` y corrige solo eso"; volver al paso 6 leyendo
   solo lo corregido. Si se agota → DETENER y reportar.
8. **Cierre:** `fase=aprobado`. Informar qué quedó, la verificación y qué probar en la app.
   **Nunca** commitear sin autorización explícita (regla 1).

## Cuándo NO usar el ciclo
Cambios de una o dos líneas, correcciones de texto o un filtro simple con su test: los hace Claude directo
(con respaldo). El ciclo es para trabajo de varios archivos o con lógica nueva.

## Tareas de carga de datos a Firestore (Colab)
Si el pedido es subir/sincronizar datos a Firestore desde Excel, PDF, CSV o API: el blueprint sigue la estructura y
las 10 reglas de `.agents/skills/colab-carga-firestore/SKILL.md` (parser puro + script + notebook que pide
credenciales + tests con fixtures REALES). Pedir al dueño una muestra real del archivo fuente ANTES del blueprint.
El capataz puede correr `python -m pytest tool/colab -q`. Incluir la regla de Firestore de la colección. Zona de
riesgo para la auditoría: la escritura a Firestore y los montos.
