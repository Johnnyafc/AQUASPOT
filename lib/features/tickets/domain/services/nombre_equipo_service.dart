// lib/features/tickets/domain/services/nombre_equipo_service.dart

import '../../../../core/enum/ticket_enums.dart';
import '../entities/mantenimiento_interno_entity.dart';
import '../entities/ticket_entity.dart';

class NombreEquipoService {
  static String deTicket(TicketEntity t) {
    final mi = t.mantenimientoInterno;
    if (mi != null) {
      return mi.tipoActivo.etiqueta;
    }
    return t.equipo.nombreLegible;
  }
}
