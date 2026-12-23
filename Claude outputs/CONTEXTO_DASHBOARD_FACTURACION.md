# Contexto — Dashboard / Reporte semanal de facturación (OV vs factura)

Última actualización: 2026-11-16. Este documento junta todo lo que hace
falta para retomar el "dashboard de facturación" (nombre interno: **reporte
semanal**) sin tener que reconstruir el contexto desde cero. Complementa
(no reemplaza) `.ai/blueprint.md`, `.ai/estado.json`, `.ai/audit.md` y
`.ai/pausado_reporte_semanal.md`, que siguen siendo la fuente de verdad del
ciclo Claude+Gemini en curso.

## 1. Qué es y para qué sirve

Pantalla nueva, independiente del Dashboard general, que muestra — para un
rango de fechas propio (por defecto la semana anterior, lunes a domingo) —
qué requerimientos **entraron** en ese rango y en qué estado de facturación
están: sin proforma, proformado sin OV, con OV sin facturar, o facturado.
Compara el subtotal de la OV contra el subtotal de la factura por ticket
(columna "Dif." en el detalle) para detectar diferencias. Se accede con un
botón desde el menú principal (`MainMenuPage`), no desde el Dashboard de
indicadores existente (ese no se tocó).

Objetivo de negocio: que Comercial/Gerencia vea de un vistazo qué quedó sin
facturar cada semana, sin tener que revisar ticket por ticket.

## 2. Dónde vive el código (arquitectura limpia, todo nuevo desde 0)

```
lib/features/reportes/
  domain/
    entities/
      reporte_semanal_entity.dart      // FiltroReporte, FilaReporteSemanal,
                                        // ResumenReporte, PendienteFacturar,
                                        // ReporteSemanalResultado, EstadoFacturacion
      facturacion_ticket_entity.dart   // FacturacionTicketEntity (1 doc Firestore = 1 ticket)
    repositories/
      facturacion_repository.dart      // abstract FacturacionRepository { obtenerTodos() }
    services/
      reporte_semanal_service.dart     // ReporteSemanalService.calcular(...) — TODA la lógica pura
    usecases/
      obtener_facturacion_usecase.dart
  data/
    models/
      facturacion_ticket_model.dart
    datasources/
      facturacion_remote_datasource.dart
      facturacion_remote_datasource_impl.dart   // lee colección Firestore `facturacion_tickets`
    repositories/
      facturacion_repository_impl.dart
  presentation/
    bloc/
      reporte_semanal_cubit.dart        // ReporteSemanalCubit: iniciar(), cambiarRango,
                                         // cambiarEquipos/Tipos/Sedes/Marcas, filtroPastel, refrescar
      reporte_semanal_state.dart        // Cargando / Listo(resultado, filtro) / Error
    pages/
      reporte_semanal_page.dart         // referenciada desde main_menu_page.dart
    services/
      generador_pdf_reporte_semanal.dart // exporta el mismo reporte a PDF
    widgets/
      barra_filtros_reporte_widget.dart  // SliverPersistentHeader con fechas + atajos +
                                          // chips Equipo/Tipo/Sede/Marca (5 filas con scroll horizontal)
      tarjetas_resumen_reporte_widget.dart
      pasteles_estado_reporte_widget.dart
      tabla_por_equipo_reporte_widget.dart   // tabla agregada "Resumen por equipo"
      tabla_detalle_reporte_widget.dart      // tabla por ticket (detalle)
      tabla_pendientes_facturar_widget.dart  // tickets sin facturar aún
      colores_reporte.dart

test/features/reportes/
  reporte_semanal_service_test.dart (o similar, unit)
  reporte_semanal_cubit_test.dart
  barra_filtros_reporte_widget_test.dart
  reporte_semanal_widgets_regresion_test.dart
```

**Estado en git: TODA la carpeta `lib/features/reportes/` y
`test/features/reportes/` está sin trackear (`??` en `git status`,
confirmado el 16/11)** — nunca se ha hecho ningún commit de este feature.
No hay nada que revertir por accidente, pero tampoco hay ningún punto de
restauración en el historial de git: los únicos respaldos son los de
`Claude outputs/respaldos/` (regla 8).

## 3. Fuente de datos (Firestore)

- Colección **`facturacion_tickets`**: un documento por ticket con los datos
  de proforma/OV/factura (`proformaExiste`, `ovNumeros`, `ovFecha`,
  `ovSubtotal`, `facturaNumero`, `facturaFecha`, `facturaSubtotal`, `estado`
  como texto: `facturado` / `aprobado_sin_facturar` / `proformado_sin_ov` /
  `sin_proforma`). La lee `FacturacionRemoteDatasourceImpl` con
  `firestore.collection('facturacion_tickets').get()` — **sin filtro de
  fecha ni paginación**: trae todos los documentos y el filtrado por rango
  se hace en memoria en `ReporteSemanalService`.
- Los tickets en sí (`TicketEntity`) se obtienen con el mismo
  `ITicketRepository`/`ObtenerTicketsUseCase` que usa el resto de la app
  (igual patrón que `DashboardBloc`). **No existe un campo `fechaCreacion`
  plano**: la fecha de entrada se deriva de
  `TicketEntity.fechaCreacionTicket` (se calcula a partir del primer evento
  del historial del ticket). No hay índices por fecha en Firestore ni
  Cloud Functions programadas para este feature — la agregación es 100%
  cliente, en memoria.
- `ReporteSemanalService.calcular(tickets, facturaciones, filtro)` cruza
  ambas listas por `ticketId` y produce `ReporteSemanalResultado` (filas,
  detalle, resumen agregado por equipo, pasteles de estado, pendientes de
  facturar).

## 4. Filtros disponibles (v10, la última iteración)

`FiltroReporte` (en `reporte_semanal_entity.dart`):
- `desde` / `hasta`: rango de fechas, selector propio (no el del Dashboard).
- `equipos: Set<TipoEquipo>` (ya existía desde v1).
- `tiposRequerimiento: Set<TipoRequerimiento>` — **solo 3 chips**:
  `reclamoGarantia`, `reparacion`, `ventaRepuesto` (decisión explícita del
  dueño: no los 7 valores del enum completo).
- `sedes: Set<Sede>` — **solo `DURAN` y `EL_GUABO`**, nunca
  `Sede.NINGUNO` (decisión explícita, confirmada dos veces).
- `marcas: Set<MarcaEquipo>` — las 6 marcas del enum (`SEINMEX`, etc.).
- `filtroPastel`: tupla `(TipoEquipo?, EstadoFacturacion)` para cuando se
  hace clic en una porción de un pastel y se quiere filtrar el detalle por
  ese cruce equipo×estado.

Todos los `Set` vacíos significan "Todos" (mismo patrón ya usado por
`equipos` desde el inicio). Se combinan con AND en
`ReporteSemanalService.calcular`.

La UI de estos filtros es `BarraFiltrosReporteDelegate` (un
`SliverPersistentHeader` fijo/pinned, SIN estado "compacto" — con
`minExtent == maxExtent` siempre muestra el contenido completo). Tiene 5
filas con scroll horizontal independiente (fechas+atajos, equipos, tipos,
sedes, marcas), cada una con su propio `ScrollController` + `Scrollbar`
visible (`thumbVisibility: true`). La altura (`_altura`) se amplió de
`104.0` a ~`224.0` para que las 3 filas nuevas no queden nunca ocultas.

## 5. Qué cambió en la v10 (última iteración, 13→16/11/2026)

Ver `.ai/blueprint.md` para el detalle línea por línea. Resumen:
1. Los 3 filtros nuevos (Tipo/Sede/Marca) descritos arriba.
2. La columna "Tipo" de la tabla **Detalle** ahora usa
   `IndicadoresPostventaService.etiquetaTipo(ticket)` (texto amigable, ej.
   "Reparación regular") en vez del nombre crudo del enum
   (`tipoRequerimiento.name`).
3. `PendienteFacturar` ganó el campo `fechaEntrada` y la tabla
   "Pendientes de facturar" (Flutter y PDF) ganó la columna **"Entrada"**,
   justo después de "Código" y antes de "Equipo".
4. Se **quitó la columna "Diferencia"** de la tabla **agregada** "Resumen
   por equipo" (widget `TablaPorEquipoReporteWidget` y la sección 2 del PDF)
   porque al sumar tickets que todavía no tienen OV+factura siempre daba
   "$0.00" y confundía. **El cálculo de `diferencia` en el dominio
   (`_calcularResumen`) NO se tocó** — sigue existiendo en `ResumenReporte`,
   solo se dejó de mostrar en esa tabla agregada. La columna "Dif." de la
   tabla **Detalle** (por ticket, donde sí tiene sentido comparar OV vs
   factura del mismo ticket) **se mantiene igual**.

### Quién hizo la v10 y por qué

El flujo normal del proyecto es Claude (`@arch`/`@audit`) + Gemini vía CLI
`agy` (`@scout`/`@capataz`/`@obrero`) coordinados por `.ai/estado.json` (ver
memoria `flujo-gemini-antigravity`). En esta iteración **Gemini (agy) fue
denegado por permisos en el paso `@capataz`** (no llegó a producir ningún
cambio; HEAD y `git status` quedaron intactos) y el dueño pidió que Claude
implementara la v10 directamente (arquitectura + código + tests), sin pasar
por Gemini. Eso es lo que está reflejado en el código actual.

#### Los dos conjuntos de "agentes" del proyecto (no confundir)

1. **Agentes de Gemini/Antigravity** (`agy`, fuera de Claude Code):
   `@scout` (explora y deja contexto en `.ai/context.md`/`.ai/orden_scout.md`),
   `@capataz` (convierte el blueprint de Claude en una lista de tareas/tests,
   ej. `.ai/4_capataz.md`) y `@obrero` (edita el código). Solo entran cuando
   el dueño pide explícitamente que el cambio lo haga Gemini. En esta v10
   quedaron fuera de juego por el permiso denegado en `@capataz`.
2. **Subagentes de Claude Code** (`.claude/agents/`, los que usa esta misma
   sesión): `tester` → `revisor`, **en ese orden, después de cada cambio**
   (el `tester` corre `flutter analyze`/`flutter test`/build y compara
   contra la línea base; el `revisor` solo lee, busca bugs/seguridad y sobre
   todo violaciones a la arquitectura limpia — regla 11 del `CLAUDE.md`).
   `preparador-commit` se usa **solo cuando el dueño ya autorizó el
   commit**: no hace `git add`/`git commit`, solo deja lista la lista exacta
   de archivos y el mensaje propuesto, verificando que no arrastre los
   falsos positivos CRLF/LF (regla 3). Para la v10, al cierre de esta
   sesión **todavía no se corrieron `tester` ni `revisor` como subagentes
   dedicados** sobre el diff final — eso sigue pendiente antes de ofrecer el
   commit (ver sección 6, pasos 1–2).

### Estado exacto al cierre de esta sesión (16/11/2026)

- El código de la v10 (los 7 archivos del blueprint) **está implementado**.
- Se agregaron/ajustaron tests widget en
  `test/features/reportes/reporte_semanal_widgets_regresion_test.dart`
  (T8: `TablaPorEquipoReporteWidget` ya no muestra "Diferencia"; T9:
  `TablaPendientesFacturarWidget` muestra la columna "Entrada") y en
  `test/features/reportes/barra_filtros_reporte_widget_test.dart` (ajuste
  de 2→5 `Scrollbar` esperados, más T10: chips de Tipo/Sede/Marca visibles,
  "Sede" sin el chip "Ninguna", y que tocar un chip actualiza el filtro del
  cubit — montado con un `FacturacionRepository`/`ITicketRepository` fake
  reales envueltos en `BlocProvider`, siguiendo el mismo patrón de fakes
  (`noSuchMethod`) que `reporte_semanal_cubit_test.dart`).
- `flutter analyze` sobre `test/features/reportes/` y `lib/features/reportes/`:
  **0 issues**.
- `flutter test test/features/reportes/` se lanzó en segundo plano al cierre
  de la sesión; **no se confirmó el resultado final** antes de que la
  sesión terminara — falta correrlo de nuevo y confirmar que pasa completo
  (T1–T10 incluidos) antes de dar la v10 por cerrada.
- `.ai/estado.json` sigue con `"fase": "obrero"` y `.ai/audit.md` sigue en
  **PENDIENTE** — el paso `@audit` formal (ver skill `auditoria`) todavía no
  se corrió sobre esta iteración.
- Nada de esto está commiteado (regla 1: nunca commitear sin autorización
  explícita en el turno).

## 6. Qué falta (orden sugerido para retomar)

1. **Confirmar que `flutter test test/features/reportes/` pasa completo**
   (incluyendo T1–T10 del blueprint) y que `flutter test` general no se
   rompió en otro lado.
2. Correr el paso `@audit` (skill `auditoria`) sobre el diff completo de la
   v10 y actualizar `.ai/audit.md` (dejar de estar en PENDIENTE) y
   `.ai/estado.json` (fase final, no "obrero").
3. Probar visualmente (`flutter run` / web) que las 5 filas de chips caben
   sin recortarse con la altura ajustada (`_altura` en
   `barra_filtros_reporte_widget.dart`) y que el PDF generado
   (`generador_pdf_reporte_semanal.dart`) se ve bien con los cambios de
   "Pendientes de facturar" (columna Entrada) y "Resumen por equipo" (sin
   Diferencia).
4. Con el visto bueno del dueño, ofrecer el commit (usar el agente
   `preparador-commit`, nunca `git add -A`/`git add .` por el problema
   CRLF/LF de la regla 3; listar los archivos exactos de
   `lib/features/reportes/` y `test/features/reportes/`).
5. **Etapa 2, totalmente pendiente y fuera del alcance de la v10**: correo
   semanal automático (Cloud Function programada) con las mismas
   definiciones de este reporte, a destinatarios configurables en el
   documento Firestore `configuracion/reporte_semanal`. Incluye mover la
   contraseña SMTP de `functions/src/index.ts` a Secret Manager (pendiente
   general del proyecto, no específico de este feature).
6. Pendiente de decidir, sin resolver aún: página aparte vs. pestaña dentro
   de otra pantalla; si el reporte necesita Excel además de PDF; horario y
   destinatarios exactos del correo de la etapa 2.

## 7. Decisiones ya cerradas (no replantear si se retoma)

- Selector de fechas propio del reporte, independiente del filtro del
  Dashboard general; por defecto semana anterior (lunes a domingo).
- Cuenta los requerimientos que **entraron** en el rango (por
  `fechaCreacionTicket`), no los que se facturaron en el rango.
- Sede nunca incluye `Sede.NINGUNO` como opción de filtro.
- Tipo de requerimiento solo expone 3 chips (garantía, reparación, venta de
  repuesto), no los 7 valores del enum.
- La barra de filtros nunca tiene un estado "compacto"/colapsado — siempre
  muestra las 5 filas completas, sin importar el `shrinkOffset`.
- "Diferencia" se quita solo de la tabla **agregada** por equipo (y su PDF);
  se mantiene en el **Detalle** por ticket.
- No se reutiliza ni se modifica `DashboardBloc` ni las pantallas del
  Dashboard de indicadores existente — este reporte es una sección nueva y
  separada, con su propio botón de acceso en `main_menu_page.dart`.

## 8. Dónde más mirar si algo no cuadra

- `.ai/blueprint.md` — especificación línea por línea de la v10 (la fuente
  más detallada de "qué debía cambiar y por qué").
- `.ai/audit.md`, `.ai/preauditoria.md`, `.ai/diff.txt`, `.ai/linea_base.json`
  — estado del ciclo de auditoría de esta iteración.
- `.ai/pausado_reporte_semanal.md` — contexto de scout original (etapas 1/2,
  qué se reutilizó de servicios existentes del Dashboard).
- `.ai/ui_spec.md`, `.ai/decision_context.md`, `.ai/orden_scout.md`,
  `.ai/context.md`, `.ai/4_capataz.md`, `.ai/peajes_reporte.md` — artefactos
  intermedios del flujo Gemini/Antigravity de iteraciones previas (v2–v9);
  pueden tener contexto de decisiones de diseño anteriores a la v10.
- `Claude outputs/respaldos/2026-11-1x_antes_reporte_semanal_*` — respaldos
  previos a cada iteración v2–v10 (regla 8), con su `RESTAURAR.ps1`.
- Memoria de Claude: `reporte-semanal.md` y `flujo-gemini-antigravity.md` en
  `C:\Users\Aquaspot\.claude\projects\...\memory\`.
