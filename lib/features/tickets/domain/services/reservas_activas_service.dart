// lib/features/tickets/domain/services/reservas_activas_service.dart
//
// 📋 Quién tiene apartado qué: a partir de los tickets activos arma, por
// código, la lista de reservas pendientes (lo pedido en la Evaluación Técnica
// menos lo ya despachado) con la fecha en que cada ticket reservó.
// Solo reglas puras (sin Flutter ni Firebase).

import '../../../../core/enum/proceso_auditoria.dart';
import '../../../../core/enum/ticket_enums.dart';
import '../entities/reserva_ticket_entity.dart';
import '../entities/ticket_entity.dart';
import 'flujo_reportes_automaticos_service.dart';
import 'reserva_aprobada_service.dart';

class ReservasActivasService {
  const ReservasActivasService._();

  /// Estados en los que el ticket ya no necesita repuestos de bodega (pasó
  /// Proceso de Trabajo, se finalizó o se anuló).
  static const Set<EstadoTicket> estadosSinNecesidad = {
    EstadoTicket.validacionFacturacion,
    EstadoTicket.entrega,
    EstadoTicket.finalizado,
    EstadoTicket.anulado,
  };

  /// ¿El ticket tiene stock apartado que todavía necesita?
  static bool aparta(TicketEntity t) =>
      FlujoReportesAutomaticosService.usa(t) &&
      t.evaluacionTecnica != null &&
      !estadosSinNecesidad.contains(t.estadoActual);

  /// Fecha en que el ticket reservó: el cierre de su Evaluación Técnica; si
  /// el historial no lo marca (tickets antiguos), la creación del ticket.
  static DateTime? fechaReserva(TicketEntity t) {
    for (final e in t.historialEventos) {
      if (e.proceso == ProcesoAuditoria.evaluacion && e.hito == HitoProceso.fin) return e.timestamp;
    }
    return t.fechaCreacionTicket;
  }

  /// Reservas pendientes de todos los tickets que apartan, agrupadas por
  /// código (en mayúsculas).
  static Map<String, List<ReservaTicket>> porCodigo(List<TicketEntity> tickets) {
    final Map<String, List<ReservaTicket>> resultado = {};
    for (final t in tickets) {
      if (!aparta(t)) continue;
      final pedido = <String, double>{};
      for (final r in t.evaluacionTecnica!.repuestosTaller) {
        final c = r.codigo.trim().toUpperCase();
        if (c.isNotEmpty) pedido[c] = (pedido[c] ?? 0) + r.cantidad;
      }
      final despachado = <String, double>{};
      for (final i in t.itemsDespachoBodega) {
        final c = i.codigo.trim().toUpperCase();
        if (c.isNotEmpty) despachado[c] = (despachado[c] ?? 0) + i.cantidadDespachada;
      }
      final fecha = fechaReserva(t);
      final aprobada = ReservaAprobadaService.estaAprobada(t);
      final fechaAprobada = aprobada ? ReservaAprobadaService.fechaAprobacion(t) : null;
      pedido.forEach((c, cant) {
        final pendiente = cant - (despachado[c] ?? 0);
        if (pendiente <= 0) return;
        (resultado[c] ??= []).add(ReservaTicket(
          ticketId: t.id,
          codigo: c,
          cantidad: pendiente,
          fecha: fecha,
          aprobada: aprobada,
          fechaAprobada: fechaAprobada,
        ));
      });
    }
    return resultado;
  }
}
