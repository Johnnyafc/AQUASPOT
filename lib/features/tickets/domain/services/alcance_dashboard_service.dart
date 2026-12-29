// lib/features/tickets/domain/services/alcance_dashboard_service.dart
import '../../../../core/enum/ticket_enums.dart';
import '../entities/ticket_entity.dart';

/// Qué tickets entran al dashboard de Reparaciones Regulares.
///
/// Solo el tipo de requerimiento "reparación". Quedan fuera los reclamos de
/// garantía, las ventas de repuesto y el mantenimiento interno (cada uno tendrá
/// su propio dashboard). El criterio es el tipo del requerimiento, no los
/// eventos de auditoría: una reparación con dictamen de garantía sigue siendo
/// reparación aquí (ese caso se corregirá aparte).
class AlcanceDashboardService {
  AlcanceDashboardService._();

  static bool esReparacionRegular(TicketEntity t) =>
      t.tipoRequerimiento == TipoRequerimiento.reparacion;

  static List<TicketEntity> soloReparaciones(Iterable<TicketEntity> tickets) =>
      tickets.where(esReparacionRegular).toList();
}
