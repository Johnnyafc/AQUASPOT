// lib/features/tickets/domain/services/periodo_dashboard_service.dart
//
// 📅 Reglas comunes de los dashboards de Mantenimiento interno y Venta de
// repuestos: periodo, fecha de creación, promedios y días por etapa.

import '../../../../core/utils/texto_busqueda.dart';
import '../entities/evento_auditoria_entity.dart';
import '../entities/ticket_entity.dart';
import 'analisis_tiempos_dashboard_service.dart';
import 'tiempos_por_proceso_service.dart';

enum PeriodoDashboard { tres, seis, doce, todo }

extension PeriodoDashboardX on PeriodoDashboard {
  String get etiqueta => switch (this) {
        PeriodoDashboard.tres => '3 meses',
        PeriodoDashboard.seis => '6 meses',
        PeriodoDashboard.doce => '12 meses',
        PeriodoDashboard.todo => 'Todo',
      };

  int? get meses => switch (this) {
        PeriodoDashboard.tres => 3,
        PeriodoDashboard.seis => 6,
        PeriodoDashboard.doce => 12,
        PeriodoDashboard.todo => null,
      };

  /// Primer día del periodo: el mes actual cuenta como uno. null = todo.
  DateTime? desde(DateTime ahora) => meses == null ? null : DateTime(ahora.year, ahora.month - meses! + 1);
}

/// Días promedio en una etapa y de cuántos tickets salen.
class EtapaPromedio {
  final String etapa;
  final double dias;
  final int tickets;
  const EtapaPromedio(this.etapa, this.dias, this.tickets);
}

/// Dos cantidades de un mes (ej. correctivas y preventivas).
class ParMensual {
  final DateTime mes;
  final int primero;
  final int segundo;
  const ParMensual(this.mes, this.primero, this.segundo);
}

class PeriodoDashboardService {
  PeriodoDashboardService._();

  static List<EventoAuditoriaEntity> eventosEnOrden(TicketEntity t) =>
      [...t.historialEventos]..sort((a, b) => a.timestamp.compareTo(b.timestamp));

  /// Creación: el primer registro de la auditoría. null si no tiene ninguno.
  static DateTime? creacion(TicketEntity t) => eventosEnOrden(t).firstOrNull?.timestamp;

  /// Sin fecha de creación solo entra en "Todo".
  static bool entra(DateTime? creacion, PeriodoDashboard periodo, DateTime ahora) {
    final desde = periodo.desde(ahora);
    return desde == null || (creacion != null && !creacion.isBefore(desde));
  }

  static double dias(DateTime a, DateTime b) => b.difference(a).inMinutes / 1440.0;

  static double? promedio(Iterable<double> valores) =>
      valores.isEmpty ? null : valores.reduce((a, b) => a + b) / valores.length;

  /// Para agrupar textos escritos distinto: sin tildes, mayúsculas ni espacios de más.
  static String clave(String texto) => TextoBusqueda.palabras(texto).join(' ');

  /// Clave por código o, si no hay, por el nombre. null si no hay ninguno.
  static String? claveDe(String codigo, String nombre) {
    final c = clave(codigo);
    if (c.isNotEmpty) return 'c|$c';
    final n = clave(nombre);
    return n.isEmpty ? null : 'n|$n';
  }

  /// Promedio de días por etapa, en el orden del flujo. Cada ticket cuenta
  /// una vez por etapa (suma sus pasadas) y solo en las que ya terminó.
  static List<EtapaPromedio> porEtapa(Iterable<TicketEntity> tickets) {
    final horas = <String, List<double>>{};
    for (final t in tickets) {
      final propias = <String, double>{};
      for (final x in TiemposPorProcesoService.calcular(t.historialEventos)) {
        propias[x.proceso] = (propias[x.proceso] ?? 0) + x.horas;
      }
      propias.forEach((etapa, h) => horas.putIfAbsent(etapa, () => []).add(h));
    }
    return [
      for (final etapa in AnalisisTiemposDashboardService.etapas)
        if (horas[etapa] != null) EtapaPromedio(etapa, promedio(horas[etapa]!)! / 24, horas[etapa]!.length),
    ];
  }

  /// Un elemento por mes: del inicio del periodo (en "Todo", el primer mes
  /// con datos) hasta el mes actual.
  static List<ParMensual> porMes({
    required Iterable<DateTime> primeros,
    required Iterable<DateTime> segundos,
    required PeriodoDashboard periodo,
    required DateTime ahora,
  }) {
    final fechas = [...primeros, ...segundos]..sort();
    if (fechas.isEmpty) return const [];
    final desde = periodo.desde(ahora) ?? DateTime(fechas.first.year, fechas.first.month);
    int en(Iterable<DateTime> l, DateTime m) => l.where((f) => f.year == m.year && f.month == m.month).length;
    return [
      for (var m = desde; !m.isAfter(ahora); m = DateTime(m.year, m.month + 1))
        ParMensual(m, en(primeros, m), en(segundos, m)),
    ];
  }
}
