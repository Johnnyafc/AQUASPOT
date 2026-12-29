import '../../../../core/enum/ticket_enums.dart';
import '../entities/ticket_entity.dart';

/// En qué datos de un requerimiento busca el buscador de las bandejas.
class BusquedaTicketsService {
  /// Mantenimiento interno: nunca cliente, contacto, campamento ni proyecto.
  static String texto(TicketEntity t) => [
        t.id,
        t.numeroSerie,
        t.mantenimientoInterno?.placa,
        t.equipo.nombreLegible,
        t.equipoDetalle,
        t.marca,
        t.fallaReportada,
        if (!t.esMantenimientoInterno) ...[
          t.clienteId,
          t.nombreContacto,
          t.campamento,
          t.codigoProyecto,
        ],
      ].whereType<String>().join(' ');

  static String ayuda(Iterable<TicketEntity> tickets) =>
      tickets.isNotEmpty && tickets.every((t) => t.esMantenimientoInterno)
          ? 'Buscar por número, placa, serie, equipo o falla'
          : 'Buscar por número, cliente, serie, equipo o falla';
}
