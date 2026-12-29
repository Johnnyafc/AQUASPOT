// lib/features/tickets/domain/usecases/cambios_despacho_usecase.dart
//
// 📦 Compras y Bodega en paralelo: cada acción se decide y se guarda sobre el
// ticket ACTUAL, dentro de una transacción (ver DespachoParaleloService).
// El `ticket` que reciben es el que tenía la pantalla: solo sirve para saber
// qué estaba viendo la persona.

import 'package:dartz/dartz.dart';

import '../../../../core/enum/proceso_auditoria.dart';
import '../../../../core/enum/ticket_enums.dart';
import '../../../../core/errors/failures.dart';
import '../entities/cambio_despacho.dart';
import '../entities/evento_auditoria_entity.dart';
import '../entities/gestion_compras_entity.dart';
import '../entities/item_despacho_bodega_entity.dart';
import '../entities/registro_despacho_entity.dart';
import '../entities/ticket_entity.dart';
import '../repositories/ticket_repository.dart';
import '../services/calculador_tiempos_operativos.dart';
import '../services/despacho_paralelo_service.dart';
import '../services/estado_despacho_service.dart';
import '../services/flujo_venta_repuesto_service.dart';

typedef _Resultado = Future<Either<Failure, TicketEntity>>;

/// Hasta dónde lleva Compras el ticket al guardar la validación.
enum DestinoValidacion { ninguno, bodega, taller }

class CambiosDespachoUseCase {
  final ITicketRepository repository;
  final DateTime Function() _ahora;

  CambiosDespachoUseCase(this.repository, {DateTime Function() ahora = DateTime.now}) : _ahora = ahora;

  _Resultado _guardar(String ticketId, CambioDespacho Function(TicketEntity actual) aplicar) =>
      repository.actualizarDespachoEnTransaccion(ticketId: ticketId, aplicar: aplicar);

  // ------------------------------------------------------------- Bodega
  _Resultado iniciarPicking({required String ticketId, required String nombreUsuario, required String rolUsuario}) {
    final ahora = _ahora();
    return _guardar(ticketId, (actual) {
      DespachoParaleloService.exigirNoAnulado(actual);
      if (!EstadoDespachoService.puedeIniciarPicking(actual)) {
        final quien = actual.pickingIniciadoPor;
        throw CambioDespachoRechazado(
            'El picking de este ticket ya fue iniciado${quien == null || quien.isEmpty ? '' : ' por $quien'}.');
      }
      return CambioDespacho(
        estadoDespacho: EstadoDespachoService.pickingEnCurso,
        pickingIniciado: (nombre: nombreUsuario, fecha: ahora),
        evento: EventoAuditoriaEntity(
          accion: 'BODEGA: INICIO DE PICKING',
          usuarioNombre: nombreUsuario,
          usuarioRol: rolUsuario,
          timestamp: ahora,
          proceso: ProcesoAuditoria.bodega,
          hito: HitoProceso.avance,
        ),
      );
    });
  }

  /// [items] es la lista de la pantalla, ya con lo despachado: de ella se toma
  /// el stock. Las cantidades salen de [registro] y del ticket actual.
  _Resultado registrarDespacho({
    required String ticketId,
    required List<ItemDespachoBodegaEntity> items,
    required RegistroDespachoEntity registro,
    required String nombreUsuario,
    required String rolUsuario,
  }) {
    final ahora = _ahora();
    return _guardar(ticketId, (actual) {
      DespachoParaleloService.exigirNoAnulado(actual);
      const reabrir = 'Cierre y vuelva a abrir la ventana.';
      if (actual.estadoDespacho == EstadoDespachoService.pickingFinalizado) {
        throw const CambioDespachoRechazado('El picking de este ticket ya fue finalizado. $reabrir');
      }
      final otro = actual.historialDespachos.where((d) => d.id == registro.id).firstOrNull;
      if (otro != null) {
        throw CambioDespachoRechazado('${otro.usuarioNombre} acaba de registrar otro picking de este ticket. $reabrir');
      }
      if (!FlujoVentaRepuestoService.esVenta(actual) && actual.tieneDespachoPendienteDeEvidencia) {
        throw const CambioDespachoRechazado('Este ticket tiene un picking esperando su evidencia. $reabrir');
      }
      final exceso = EstadoDespachoService.motivoExcesoDespacho(actual, registro.items);
      if (exceso != null) throw CambioDespachoRechazado(exceso);

      final nuevos = actual.itemsDespachoBodega.isEmpty
          ? items
          : DespachoParaleloService.sumarDespacho(
              DespachoParaleloService.unirStock(actuales: actual.itemsDespachoBodega, propios: items), registro);
      final completo = nuevos.isNotEmpty && nuevos.every((i) => i.despachadoCompletamente);
      return CambioDespacho(
        items: nuevos,
        despachoNuevo: registro,
        estadoDespacho: EstadoDespachoService.despachoParcial,
        tiempos: CalculadorTiemposOperativos.actualizarMetricasBodega(
          ticket: actual,
          itemsActualizados: nuevos,
          esDespachoCompleto: completo,
          timestamp: ahora,
        ),
        // 📦 El ticket no pasa solo a Proceso de Trabajo: eso lo hace
        // "Finalizar picking", con todo despachado y con evidencia.
        evento: EventoAuditoriaEntity(
          accion: 'BODEGA: PICKING PARCIAL ${registro.id} LISTO PARA RETIRO (${registro.items.length} ítems)'
              '${completo ? ' - 100 % RECOLECTADO, PENDIENTE DE FINALIZAR PICKING' : ''}',
          usuarioNombre: nombreUsuario,
          usuarioRol: rolUsuario,
          timestamp: ahora,
          proceso: ProcesoAuditoria.bodega,
          hito: HitoProceso.avance,
        ),
      );
    });
  }

  _Resultado finalizarPicking({required String ticketId, required String nombreUsuario, required String rolUsuario}) {
    final ahora = _ahora();
    return _guardar(ticketId, (actual) {
      DespachoParaleloService.exigirNoAnulado(actual);
      final motivo = EstadoDespachoService.motivoNoFinaliza(actual);
      if (motivo != null) throw CambioDespachoRechazado('No se puede finalizar el picking: $motivo');
      // Solo se mueve si el ticket aún no pasó de ahí.
      final avanza = !const {
        EstadoTicket.validacionFacturacion,
        EstadoTicket.entrega,
        EstadoTicket.finalizado,
      }.contains(actual.estadoActual);
      final despachos = '(${actual.historialDespachos.length} despacho(s))';
      return CambioDespacho(
        estadoDespacho: EstadoDespachoService.pickingFinalizado,
        pickingFinalizado: (nombre: nombreUsuario, fecha: ahora),
        // 🛒 Venta de Repuesto: del picking pasa a Entrega (no al taller).
        estadoNuevo: avanza ? FlujoVentaRepuestoService.estadoTrasPicking(actual) : null,
        evento: EventoAuditoriaEntity(
          accion: !avanza
              ? 'BODEGA: FIN DE PICKING $despachos'
              : FlujoVentaRepuestoService.esVenta(actual)
                  ? 'BODEGA: FIN DE PICKING — REPUESTOS LISTOS PARA RETIRO, PASA A ENTREGA (VENTA) $despachos'
                  : 'BODEGA: FIN DE PICKING Y TRANSFERENCIA A PROCESO DE TRABAJO $despachos',
          usuarioNombre: nombreUsuario,
          usuarioRol: rolUsuario,
          timestamp: ahora,
          proceso: ProcesoAuditoria.bodega,
          hito: HitoProceso.fin,
          habilita: avanza ? FlujoVentaRepuestoService.procesosTrasPicking(actual) : const [],
        ),
      );
    });
  }

  /// Al abrir la ventana de despacho: guarda solo el stock recalculado, y nada
  /// si no cambió.
  _Resultado sincronizarStock({required String ticketId, required List<ItemDespachoBodegaEntity> items}) =>
      _guardar(ticketId, (actual) {
        final nuevos = DespachoParaleloService.unirStock(actuales: actual.itemsDespachoBodega, propios: items);
        return DespachoParaleloService.iguales(nuevos, actual.itemsDespachoBodega)
            ? const CambioDespacho()
            : CambioDespacho(items: nuevos);
      });

  /// Tickets antiguos sin `estadoDespacho`: escribe el deducido, si nadie lo
  /// puso mientras tanto.
  _Resultado completarEstadoDespacho(String ticketId) => _guardar(
      ticketId,
      (actual) => actual.estadoDespacho != null || actual.requiereValidacionSimpleBodega
          ? const CambioDespacho()
          : CambioDespacho(estadoDespacho: EstadoDespachoService.deducido(actual)));

  // ------------------------------------------------------------ Compras
  _Resultado registrarOrdenCompra({
    required TicketEntity ticket,
    required List<String> urlsOrdenCompra,
    required String observacion,
    required List<ItemDespachoBodegaEntity>? items,
    required String nombreUsuario,
    required String rolUsuario,
  }) {
    final ahora = _ahora();
    return _guardar(ticket.id, (actual) {
      final estado = DespachoParaleloService.avanzarA(EstadoTicket.compras, actual: actual, visto: ticket.estadoActual);
      final previa = actual.gestionCompras;
      return CambioDespacho(
        // Si alguien más ya subió órdenes, se conservan.
        gestionCompras: GestionComprasEntity(
          urlsOrdenCompra: {...?previa?.urlsOrdenCompra, ...urlsOrdenCompra}.toList(),
          observacion: observacion.trim().isEmpty ? (previa?.observacion ?? observacion) : observacion,
        ),
        items: DespachoParaleloService.unirCompras(
          actuales: actual.itemsDespachoBodega,
          vistos: ticket.itemsDespachoBodega,
          propios: _itemsDeCompras(ticket, items, ahora),
        ),
        // Permanece en Compras para la Validación Bodega.
        estadoNuevo: estado,
        evento: EventoAuditoriaEntity(
          accion: urlsOrdenCompra.isEmpty
              ? 'COMPRAS LIBERADAS (ABASTECIMIENTO DIRECTO DESDE STOCK BODEGA)'
              : 'ÓRDENES DE COMPRA EXTERNAS REGISTRADAS MÚLTIPLE',
          usuarioNombre: nombreUsuario,
          usuarioRol: rolUsuario,
          timestamp: ahora,
          proceso: ProcesoAuditoria.compras,
          hito: HitoProceso.fin,
          habilita: const [ProcesoAuditoria.validacionBodega],
        ),
      );
    });
  }

  /// Lista de la pantalla o, si aún no hay, los repuestos de la evaluación.
  static List<ItemDespachoBodegaEntity> _itemsDeCompras(
      TicketEntity ticket, List<ItemDespachoBodegaEntity>? items, DateTime ahora) {
    final lista = items ?? ticket.itemsDespachoBodega;
    if (lista.isEmpty) {
      return [
        for (final r in ticket.evaluacionTecnica?.repuestosTaller ?? const [])
          ItemDespachoBodegaEntity(
            codigo: r.codigo,
            descripcion: r.descripcion,
            unidad: r.unidad,
            cantidadSolicitada: r.cantidad,
            stockDisponibleAlEvaluar: 0,
            fechaSolicitud: ticket.historialEventos.firstOrNull?.timestamp ?? ahora,
          ),
      ];
    }
    if (items != null) return items;
    return [
      for (final i in lista) i.copyWith(validadoPorCompras: i.validadoPorCompras || i.tieneStockSuficiente),
    ];
  }

  _Resultado validarRepuestos({
    required TicketEntity ticket,
    required List<ItemDespachoBodegaEntity> items,
    required DestinoValidacion destino,
    required String nombreUsuario,
    required String rolUsuario,
  }) {
    final ahora = _ahora();
    return _guardar(ticket.id, (actual) {
      final estado = switch (destino) {
        DestinoValidacion.ninguno => null,
        DestinoValidacion.bodega =>
          DespachoParaleloService.avanzarA(EstadoTicket.bodega, actual: actual, visto: ticket.estadoActual),
        DestinoValidacion.taller =>
          DespachoParaleloService.avanzarA(EstadoTicket.procesoTrabajo, actual: actual, visto: ticket.estadoActual),
      };
      DespachoParaleloService.exigirNoAnulado(actual);
      final nuevos = DespachoParaleloService.unirCompras(
          actuales: actual.itemsDespachoBodega, vistos: ticket.itemsDespachoBodega, propios: items);
      final validados = nuevos.where((i) => i.validadoPorCompras).length;
      final cuenta = '$validados/${nuevos.length}';
      // Si el ticket ya iba más adelante, no hubo transferencia: el historial no
      // lo dice ni vuelve a abrir los tiempos de Bodega o Taller.
      final pasaA = estado == null ? DestinoValidacion.ninguno : destino;
      return CambioDespacho(
        items: nuevos,
        estadoNuevo: estado,
        tiempos: CalculadorTiemposOperativos.actualizarMetricasCompras(ticket: actual, items: nuevos, timestamp: ahora),
        evento: EventoAuditoriaEntity(
          accion: switch (pasaA) {
            DestinoValidacion.taller =>
              'COMPRAS: VALIDACIÓN EN BODEGA APROBADA - TRANSFERIDO DIRECTO A PROCESO DE TRABAJO',
            DestinoValidacion.bodega => 'COMPRAS: VALIDACIÓN COMPLETA ($cuenta) Y TRANSFERENCIA A BODEGA',
            DestinoValidacion.ninguno => destino == DestinoValidacion.ninguno
                ? 'COMPRAS: VALIDACIÓN PARCIAL DE REPUESTOS ($cuenta validados)'
                : 'COMPRAS: VALIDACIÓN COMPLETA ($cuenta)',
          },
          usuarioNombre: nombreUsuario,
          usuarioRol: rolUsuario,
          timestamp: ahora,
          proceso: ProcesoAuditoria.validacionBodega,
          hito: destino == DestinoValidacion.ninguno ? HitoProceso.avance : HitoProceso.fin,
          habilita: switch (pasaA) {
            DestinoValidacion.taller => const [ProcesoAuditoria.taller],
            DestinoValidacion.bodega => const [ProcesoAuditoria.bodega],
            DestinoValidacion.ninguno => destino == DestinoValidacion.ninguno && validados > 0 ? const [ProcesoAuditoria.bodega] : const [],
          },
        ),
      );
    });
  }
}
