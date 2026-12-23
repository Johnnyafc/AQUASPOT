// lib/features/tickets/domain/services/reserva_aprobada_service.dart
//
// ✅ Reserva OFICIAL (aprobada) de repuestos.
//
// Todo requerimiento con flujo automático aparta su stock al guardar la
// Evaluación Técnica (`stockReservado`). Esa reserva solo es una GUÍA de
// compra hasta que el requerimiento pasa de Cotizado a Costos (garantía de
// servicio: al llegar a Costos; OT: al evaluarse). Desde ese momento su
// pendiente también cuenta en `stockReservadoAprobado`: es intocable para
// los demás y es lo que manda la disponibilidad en Compras, Validación Bodega
// y Despacho. Se libera igual que la otra (picking, anulación, fin de Proceso
// de Trabajo, finalización).
//
// Solo reglas puras (sin Flutter ni Firebase).
import '../../../../core/enum/proceso_auditoria.dart';
import '../../../../core/enum/ticket_enums.dart';
import '../entities/ticket_entity.dart';
import 'reservas_activas_service.dart';

class ReservaAprobadaService {
  const ReservaAprobadaService._();

  /// Estados en los que el requerimiento ya pasó de Cotizado a Costos y
  /// todavía necesita repuestos de bodega.
  static const Set<EstadoTicket> estadosAprobados = {
    EstadoTicket.costos,
    EstadoTicket.compras,
    EstadoTicket.bodega,
    EstadoTicket.procesoTrabajo,
  };

  /// ¿El ticket ya está en la etapa en que su reserva es oficial? (ya pasó
  /// a Costos, o es una OT, o el servidor ya la marcó).
  static bool esEtapaAprobada(TicketEntity t) =>
      t.reservaAprobadaAplicada || t.esMantenimientoInterno || estadosAprobados.contains(t.estadoActual);

  /// ¿Lo que el ticket tiene apartado ya es reserva oficial?
  static bool estaAprobada(TicketEntity t) => ReservasActivasService.aparta(t) && esEtapaAprobada(t);

  /// ¿Hay que sumar ahora su pendiente al contador oficial del inventario?
  static bool correspondeAplicar(TicketEntity t) => !t.reservaAprobadaAplicada && estaAprobada(t);

  /// Orden de llegada en el reparto oficial: la fecha guardada al aplicar la
  /// reserva; en tickets anteriores, la OV anexada (Comercial), el dictamen
  /// de garantía aprobada o, si no hay ninguno (OT), su Evaluación Técnica.
  static DateTime? fechaAprobacion(TicketEntity t) {
    if (t.fechaReservaAprobada != null) return t.fechaReservaAprobada;
    for (final e in t.historialEventos) {
      if (e.proceso == ProcesoAuditoria.aprobacionCliente && e.hito == HitoProceso.fin) return e.timestamp;
    }
    for (final e in t.historialEventos) {
      if (e.accion.toUpperCase().startsWith('GARANTÍA APROBADA')) return e.timestamp;
    }
    return ReservasActivasService.fechaReserva(t);
  }
}
