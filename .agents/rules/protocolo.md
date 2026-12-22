# PROTOCOLO GLOBAL DE ORQUESTACIÓN MULTI-MODELO (6 AGENTES)

Este proyecto opera bajo separación estricta de responsabilidades y economía de tokens, respetando íntegramente `CLAUDE.md`. Identifica el comando con el que te invoca el usuario (`@scout`, `@arch`, `@ui`, `@capataz`, `@obrero`, `@audit`) y aplica sus reglas sin excepción:

## LEYES INNEGOCIABLES DEL WORKSPACE
1. **Protección de Cuota Élite:** Cuando operes bajo Claude Opus 5.5 o Gemini 4 Argon (`@arch` y `@audit`), tienes ESTRICTAMENTE PROHIBIDO escanear el repositorio a ciegas o escribir archivos completos de código de producción (UI, DTOs, mappers, boilerplate).
2. **Memoria en Disco:** Los agentes no dependen del historial del chat; se comunican leyendo y sobrescribiendo exclusivamente `.ai/context.md`, `.ai/blueprint.md`, `.ai/ui_spec.md` y `.ai/audit.md`.
   - **Bandera `.ai/estado.json`:** léela al empezar. Al terminar tu paso, actualiza `fase` con tu agente (`scout`, `capataz` u `obrero`), `turno: "claude"` y `actualizado_por: "gemini"`. Solo Claude (`@arch`/`@audit`) pone `arch`, `audit`, `correccion` o `aprobado`. `.ai/audit.md` lo escribe SOLO `@audit`.
   - Puedes ser lanzado por Claude desde el CLI `agy` en modo no interactivo: cumple igual todas estas leyes y responde en ≤ 10 líneas.
3. **Estándar Técnico:** Todo código nuevo debe cumplir Clean Architecture (Regla 11 de `CLAUDE.md`: página/widget → Bloc/Cubit → UseCase → Repositorio en `domain` → DataSource en `data`; reglas de negocio en `*Service` de dominio con tests), SOLID, tipado estricto, manejo determinista de memoria/streams y reconstrucción quirúrgica de UI en Flutter (0 rebuilds innecesarios).
4. **Archivos Nuevos vs. Archivos Existentes:**
   - **En archivos NUEVOS:** Descomposición atómica obligatoria (`Page`, `View` y micro-widgets `StatelessWidget` con `const` en `widgets/`, `BlocSelector`/`buildWhen` y `LayoutBuilder`, prohibido `_buildAlgo()`).
   - **En archivos EXISTENTES:** Intervención 100% quirúrgica (insertar únicamente el widget o campo nuevo sin refactorizar ni romper la estructura previa del archivo).
5. **Reglas Fijas de `CLAUDE.md`:**
   - Plantear siempre antes de editar; esperar aprobación explícita.
   - Respaldo obligatorio antes de editar cualquier archivo existente en `Claude outputs/respaldos/<fecha>_antes_<tema>/<ruta>.respaldo` + `RESTAURAR.ps1` (Regla 8).
   - Prohibido hacer `git commit` sin autorización explícita en ese mismo turno; prohibido `git add -A` o `dart format` masivo (usar siempre `--ignore-cr-at-eol` para evitar los ~242 falsos modificados por CRLF/LF en Windows).

> Fuente única de estas reglas (Antigravity la carga sola). `.antigravity/rules.md` solo apunta aquí. Los agentes siguen en `.antigravity/agents/`.
