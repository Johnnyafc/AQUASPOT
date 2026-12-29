import 'package:aquaspot_postventa/features/fallas/domain/entities/metrica_falla_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';

/// Reglas puras del diagnóstico de falla en la Evaluación Técnica.
class DiagnosticoEvaluacionService {
  const DiagnosticoEvaluacionService._();

  /// Devuelve una copia del ticket con el diagnóstico reemplazado por [fallas]
  /// (copia defensiva de la lista).
  static TicketEntity conDiagnostico(
    TicketEntity ticket,
    List<DiagnosticoFallaEntity> fallas,
  ) {
    return ticket.copyWith(diagnosticoFallas: List.of(fallas));
  }

  /// Partes no vacías de categoría, subcategoría y falla unidas con " › ".
  static String etiqueta(DiagnosticoFallaEntity f) {
    final partes = [f.categoria, f.subcategoria, f.falla]
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty);
    return partes.join(' › ');
  }

  /// Regla del listener de la Evaluación Técnica: solo reacciona si hay un envío iniciado.
  static bool debeReaccionar({required bool envioIniciado}) {
    return envioIniciado;
  }
}
