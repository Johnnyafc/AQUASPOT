import '../../../../core/enum/ticket_enums.dart';
import '../entities/ticket_entity.dart';

/// Qué requerimientos salen en las bandejas cuya regla no depende de otra
/// etapa. Un anulado no sale en ninguna: queda solo en el Historial.
class BandejasProcesoService {
  /// Entrega admite la guía o la factura desde cualquier etapa anterior.
  /// Las OT de mantenimiento interno no se entregan: finalizan en el taller.
  static bool enEntrega(TicketEntity t) => entregaAbierta(t) && !t.esMantenimientoInterno;

  /// Aún se le pueden subir o reemplazar documentos de entrega.
  static bool entregaAbierta(TicketEntity t) =>
      t.estadoActual != EstadoTicket.finalizado && t.estadoActual != EstadoTicket.anulado;

  /// Recepción Bodega muestra las órdenes de retiro del requerimiento.
  static bool enRecepcionBodega(TicketEntity t) => t.estadoActual != EstadoTicket.anulado;
}
