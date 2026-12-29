---
name: auditar-reservas
description: Audita (solo lectura) y, con aprobación del dueño, corrige los DOS contadores de reserva de inventario_bodega (stockReservado = guía de compra, stockReservadoAprobado = reserva oficial) y la marca de reserva oficial de los tickets en el Firestore REAL de Aquaspot Postventa, comparándolos con lo que justifican los tickets activos. Úsalo cuando el dueño sospeche que la reserva de stock está mal, pida revisar/limpiar reservas, tras desplegar código que toque la reserva, o tras cambios de flujo (evaluación técnica, paso a Costos, anulación, picking, finalización).
---

# Auditar y corregir reservas de stock (dos contadores)

En `inventario_bodega` hay **dos contadores por código**:

| Campo | Qué es | Quién lo mueve |
|---|---|---|
| `stockReservado` | **Guía de compra.** Todo lo apartado por tickets con flujo automático (`FlujoReportesAutomaticosService.usa`) desde que guardan su Evaluación Técnica. | Suma al evaluar; ajuste por delta en Comercial (evaluación y cotización); resta en picking, anulación, fin de Proceso de Trabajo y finalización. |
| `stockReservadoAprobado` | **Reserva OFICIAL** (desde 2026-11-19). Solo lo pendiente de requerimientos que pasaron de Cotizado a Costos (garantía de servicio al llegar a Costos, OT al evaluarse). Es intocable para los demás y manda la disponibilidad en Compras, Validación Bodega y Despacho. | `aplicarReservaAprobada` (vía `SincronizarReservaStockUseCase`) suma y marca el ticket; resta en las mismas liberaciones que el otro. |

Cada ticket oficial lleva `reservaAprobadaAplicada: true` y `fechaReservaAprobada` (orden de llegada del reparto).
El reparto por requerimiento NO se guarda: la app lo calcula con el stock físico del momento (`asignadoOficial`),
así que una carga de stock se reparte sola por orden de paso a Costos.

**Esperado por código** (pendiente = `repuestosTaller.cantidad − itemsDespachoBodega.cantidadDespachada`, sin
negativos; tickets con flujo automático, no ventas, con repuestos y sin `reservaPendienteLiberada`):
- `stockReservado`: tickets no anulados ni finalizados.
- `stockReservadoAprobado`: tickets oficiales (marcados, OT, o en costos/compras/bodega/procesoTrabajo), nunca en
  validacionFacturacion, entrega, finalizado ni anulado. Mismas reglas que `ReservaAprobadaService`.

## Requisitos
- Sesión de gcloud iniciada (`gcloud auth list`); el script usa `gcloud auth print-access-token` contra la API REST
  de Firestore del proyecto `aquaspot-postventa` (base REAL).
- Python 3 (`python -I -X utf8`).

## Pasos
1. **Auditar (solo lectura, siempre primero):**
   `python -I -X utf8 .claude/skills/auditar-reservas/corregir_reservas.py auditar`
   Muestra, por contador, cuántos códigos no cuadran, el total de más / de menos y los peores códigos, más los
   tickets oficiales que aún no están marcados. Resume al dueño en tabla, separando los dos contadores. Una
   diferencia en `stockReservado` no cambia lo que ve Compras (solo es guía); una en `stockReservadoAprobado` sí.
   No imprimas datos de clientes (el script no los lee).
2. **Pedir aprobación explícita** antes de escribir: es la base real. Di cuántos códigos y tickets se tocarán y
   qué campos. Recomienda hacerlo cuando no haya picking en curso.
3. **Aplicar (solo con el sí del dueño):**
   `python -I -X utf8 .claude/skills/auditar-reservas/corregir_reservas.py aplicar`
   Guarda el respaldo en `Claude outputs/respaldos/<fecha-hora>_antes_corregir_reservas/reservas_antes.json`
   (valores anteriores de los dos contadores y tickets marcados) y corrige con precondición de `updateTime` (si
   alguien cambió el documento en ese instante lo omite y lo reporta). Marca los tickets oficiales que falten.
4. **Verificar:** vuelve a correr `auditar`; debe dar 0 diferencias y 0 tickets sin marcar.
5. **Si algo sale mal:** `python -I -X utf8 .claude/skills/auditar-reservas/corregir_reservas.py restaurar [carpeta]`
   devuelve los contadores a los valores del respaldo (los campos que no existían se borran) y desmarca los tickets
   marcados. Por defecto usa el respaldo más reciente; también entiende los respaldos antiguos (solo `stockReservado`).

## Qué NO hace
- No toca `stockDisponible` ni ningún otro campo.
- No arregla la causa: si aparece deriva, revisa el código (liberaciones que no corrieron, versiones viejas de la
  app en producción, anulaciones antiguas, repuestos que no existen en inventario).
- No resuelve el caso de un requerimiento que vuelve de Costos a Comercial: su marca oficial sigue puesta.

## Historial
- 2026-11-17: primera corrida. 50 de 1271 códigos con diferencia (1949 reservados vs 1521 esperados); corregidos y
  verificados en 0. Respaldo en `Claude outputs/respaldos/2026-11-17_antes_corregir_reservas/`.
- 2026-11-19: nace `stockReservadoAprobado`. Backfill de REQ-00129 y REQ-00133 (17 códigos, 61 unidades), respaldo
  en `Claude outputs/respaldos/2026-11-19_162145_antes_backfill_reserva_oficial/`. Skill extendida a los dos
  contadores; primera auditoría: oficial en 0 diferencias, `stockReservado` con 28 códigos y 150 de más;
  corregidos y verificados en 0 (respaldo en `Claude outputs/respaldos/2026-11-19_162620_antes_corregir_reservas/`).
