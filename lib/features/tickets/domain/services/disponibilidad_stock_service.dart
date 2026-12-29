// lib/features/tickets/domain/services/disponibilidad_stock_service.dart
//
// 📦 Cuánto stock puede usar UN ticket de un código del inventario.
//
// El inventario guarda UN solo contador `stockReservado` por código: la suma de lo
// que apartaron todos los tickets con flujo automático (ver
// `FlujoReportesAutomaticosService.usa`). Para decidir si a un ticket le alcanza
// el stock (Compras, Validación Bodega, Despacho) no sirve el stock físico solo:
// hay que restar lo apartado por los OTROS tickets, pero NO lo que este mismo
// ticket ya apartó (sería contarlo contra sí mismo).
//
//   neto para el ticket = stockDisponible − (stockReservado − reservaPropia)
//
// Desde 2026-11-19 la disponibilidad que manda es la OFICIAL: solo restan las
// reservas APROBADAS (requerimientos que ya pasaron de Cotizado a Costos, ver
// `ReservaAprobadaService`), que son intocables. Lo apartado por los que aún
// no llegan a Costos sigue disponible y solo se muestra como guía de compra.
//
// Reglas puras, sin Flutter ni Firebase.

import 'dart:math' as math;

import '../../../inventario/domain/entities/item_inventario_entity.dart';
import '../entities/reserva_ticket_entity.dart';
import '../entities/ticket_entity.dart';
import 'flujo_reportes_automaticos_service.dart';
import 'reserva_aprobada_service.dart';

class DisponibilidadStockService {
  const DisponibilidadStockService._();

  /// Lo que ESTE ticket tiene apartado de un código y aún no despachó.
  /// Solo reservan los tickets con flujo automático; el resto no aparta nada.
  static double reservaPropia(TicketEntity ticket, double cantidadPendiente) {
    if (!FlujoReportesAutomaticosService.usa(ticket)) return 0.0;
    return cantidadPendiente > 0 ? cantidadPendiente : 0.0;
  }

  /// Lo que ESTE ticket tiene en la reserva OFICIAL de un código (solo si su
  /// reserva ya está aprobada).
  static double reservaPropiaAprobada(TicketEntity ticket, double cantidadPendiente) {
    if (!FlujoReportesAutomaticosService.usa(ticket) || !ReservaAprobadaService.esEtapaAprobada(ticket)) return 0.0;
    return cantidadPendiente > 0 ? cantidadPendiente : 0.0;
  }

  /// Stock que el ticket puede usar: físico menos lo apartado por otros
  /// tickets. Nunca negativo.
  static double netoParaTicket({
    required double stockDisponible,
    required double stockReservado,
    required double reservaPropia,
  }) {
    final otros = math.max(stockReservado - reservaPropia, 0.0);
    return math.max(stockDisponible - otros, 0.0);
  }

  /// Igual que [netoParaTicket] a partir del ticket y del ítem de inventario.
  /// Devuelve `null` si el código no existe en inventario (el llamador decide
  /// qué usar entonces).
  ///
  /// Disponibilidad OFICIAL. Si se pasan [reservasDelCodigo] (todas las
  /// reservas activas de ese código), el stock se reparte entre las reservas
  /// aprobadas POR ORDEN DE LLEGADA ([asignadoOficial]); si no, se usa el
  /// contador `stockReservadoAprobado` ([netoParaTicket]).
  static double? stockParaTicket({
    required TicketEntity ticket,
    required double cantidadPendiente,
    required ItemInventarioEntity? inventario,
    List<ReservaTicket>? reservasDelCodigo,
  }) {
    if (inventario == null) return null;
    if (reservasDelCodigo != null) {
      return asignadoOficial(
        ticketId: ticket.id,
        stockDisponible: inventario.stockDisponible,
        reservas: reservasDelCodigo,
      );
    }
    return netoParaTicket(
      stockDisponible: inventario.stockDisponible,
      stockReservado: inventario.stockReservadoAprobado,
      reservaPropia: reservaPropiaAprobada(ticket, cantidadPendiente),
    );
  }

  /// Reparte el stock físico entre las reservas de UN código por orden de
  /// llegada (fecha de reserva; sin fecha al final; empate por id del ticket)
  /// y devuelve lo que le toca a [ticketId]. Si el ticket no aparta ese
  /// código, le queda lo que sobre después de todas las reservas.
  ///
  /// [fechaDe]: qué fecha ordena (por defecto la de la Evaluación Técnica).
  static double asignadoPorOrden({
    required String ticketId,
    required double stockDisponible,
    required List<ReservaTicket> reservas,
    DateTime? Function(ReservaTicket r)? fechaDe,
  }) {
    final fecha = fechaDe ?? (ReservaTicket r) => r.fecha;
    final ordenadas = [...reservas]..sort((a, b) {
        final fa = fecha(a), fb = fecha(b);
        if (fa != null && fb != null && fa != fb) return fa.compareTo(fb);
        if (fa == null && fb != null) return 1;
        if (fa != null && fb == null) return -1;
        return a.ticketId.compareTo(b.ticketId);
      });
    var restante = math.max(stockDisponible, 0.0);
    for (final r in ordenadas) {
      final toca = math.min(r.cantidad, restante);
      if (r.ticketId == ticketId) return toca;
      restante -= toca;
    }
    return restante;
  }

  /// Reparto OFICIAL: solo entre las reservas aprobadas, por la fecha en que
  /// cada requerimiento pasó a Costos. Si [ticketId] no tiene reserva
  /// aprobada, le queda lo que sobre después de todas ellas (lo apartado por
  /// los que aún no llegan a Costos NO se descuenta).
  static double asignadoOficial({
    required String ticketId,
    required double stockDisponible,
    required List<ReservaTicket> reservas,
  }) =>
      asignadoPorOrden(
        ticketId: ticketId,
        stockDisponible: stockDisponible,
        reservas: reservas.where((r) => r.aprobada).toList(),
        fechaDe: (r) => r.fechaAprobada ?? r.fecha,
      );

  /// Guía de compra: cuánto más piden de este código los OTROS requerimientos
  /// que aún no llegan a Costos (no le quita stock a nadie).
  static double guiaSinOv({required String ticketId, required List<ReservaTicket> reservas}) => reservas
      .where((r) => !r.aprobada && r.ticketId != ticketId)
      .fold(0.0, (suma, r) => suma + r.cantidad);

  /// Reserva oficial (intocable) de los OTROS requerimientos de este código.
  static double aprobadoPorOtros({required String ticketId, required List<ReservaTicket> reservas}) => reservas
      .where((r) => r.aprobada && r.ticketId != ticketId)
      .fold(0.0, (suma, r) => suma + r.cantidad);

  /// ¿Alcanza el stock del ticket para lo que falta de este repuesto?
  static bool alcanza({required double stockParaTicket, required double cantidadPendiente}) =>
      stockParaTicket >= cantidadPendiente;
}
