// lib/features/tickets/domain/services/analisis_tiempos_dashboard_service.dart
//
// 📈 Cálculos de tres gráficos del Dashboard de Reparaciones:
//   1. Días por etapa: un punto por (ticket, etapa); en rojo si supera el
//      doble de la mediana de su etapa.
//   2. Días desde que el cliente aprobó la orden de venta hasta que se le
//      entregó el equipo, por mes de entrega (mediana).
//   3. Tickets aprobados y aún sin entregar al cierre de cada mes.
// Solo cálculo, sin Flutter ni Firebase; probado en
// test/analisis_tiempos_dashboard_test.dart.
//
// El tiempo de cada etapa sale de TiemposPorProcesoService, sin cambiar sus
// resultados. Aquí solo se agrega el tiempo que LLEVA la etapa actual de un
// ticket abierto, y únicamente si la auditoría dice cuándo empezó: en un
// ticket antiguo sin esa marca no se inventa la fecha (no hay punto).

import 'package:equatable/equatable.dart';
import '../../../../core/enum/proceso_auditoria.dart';
import '../../../../core/enum/ticket_enums.dart';
import '../entities/evento_auditoria_entity.dart';
import 'tiempos_por_proceso_service.dart';

/// Tiempo de un ticket en una etapa. [abierta] = sigue ahí (tiempo que lleva).
class PuntoEtapa extends Equatable {
  final String ticketId;
  final String etapa;
  final double horas;
  final bool abierta;

  const PuntoEtapa({required this.ticketId, required this.etapa, required this.horas, this.abierta = false});

  double get dias => horas / 24;

  @override
  List<Object?> get props => [ticketId, etapa, horas, abierta];
}

/// Una columna del gráfico: los puntos de la etapa y su mediana.
class EtapaAnalizada {
  final String etapa;
  final List<PuntoEtapa> puntos;

  /// Mediana en horas de los tramos ya cerrados (null si no hay ninguno).
  final double? medianaHoras;
  final int cerrados;

  const EtapaAnalizada({required this.etapa, required this.puntos, required this.medianaHoras, required this.cerrados});

  /// Hay datos suficientes para decir qué es "normal" en esta etapa.
  bool get comparable =>
      cerrados >= AnalisisTiemposDashboardService.minimoCerrados && (medianaHoras ?? 0) > 0;

  bool esAtipico(PuntoEtapa p) =>
      comparable && p.horas > medianaHoras! * AnalisisTiemposDashboardService.vecesMediana;
}

/// Fechas clave de un ticket. [aprobacion] = el cliente aprobó la orden de
/// venta. [fin] = entrega o anulación (null: aún por entregar).
class CicloTicket {
  final DateTime aprobacion;
  final DateTime? fin;
  final bool entregado;

  const CicloTicket({required this.aprobacion, this.fin, this.entregado = false});
}

/// Un mes de los gráficos de línea. [valor] null = sin dato (no es cero).
class ValorMensual {
  final DateTime mes;
  final double? valor;
  final int tickets;

  const ValorMensual({required this.mes, required this.valor, required this.tickets});
}

class AnalisisTiemposDashboardService {
  AnalisisTiemposDashboardService._();

  static const int minimoCerrados = 5;
  static const double vecesMediana = 2;

  /// Etapas del flujo, en orden, con el nombre que usa el dashboard.
  static const List<String> etapas = [
    'Recepción', 'Evaluación Técnica', 'Revisión Garantía', 'En cotización',
    'Proforma enviada', 'Costos', 'Compras', 'Validación Bodega', 'Despacho',
    'Proceso de Trabajo', 'Revisión de pagos', 'Entrega',
  ];

  static double? mediana(Iterable<double> valores) {
    final v = valores.toList()..sort();
    if (v.isEmpty) return null;
    final m = v.length ~/ 2;
    return v.length.isOdd ? v[m] : (v[m - 1] + v[m]) / 2;
  }

  // ---------------------------------------------------------------------------
  // 1. Días por etapa
  // ---------------------------------------------------------------------------

  /// Procesos que pueden estar trabajando el ticket en su estado actual. En
  /// "compras", si Compras ya emitió la orden, lo que corre es la validación.
  static List<ProcesoAuditoria> _procesosDe(EstadoTicket estado) => switch (estado) {
        EstadoTicket.compras => const [ProcesoAuditoria.compras, ProcesoAuditoria.validacionBodega],
        _ => [?procesoDeEstado(estado)],
      };

  /// Posición del evento que abrió el proceso, si sigue abierto.
  static int? _apertura(List<EventoAuditoriaEntity> eventos, ProcesoAuditoria p) {
    int? abierto;
    for (var i = 0; i < eventos.length; i++) {
      final e = eventos[i];
      if (e.proceso == ProcesoAuditoria.admin) abierto = null;
      if (e.proceso == p && e.hito == HitoProceso.fin) abierto = null;
      if ((e.proceso == p && e.hito == HitoProceso.inicio) || e.habilita.contains(p)) abierto ??= i;
    }
    return abierto;
  }

  static Map<String, double> _horasPorEtapa(List<EventoAuditoriaEntity> eventos) {
    final horas = <String, double>{};
    for (final x in TiemposPorProcesoService.calcular(eventos)) {
      horas[x.proceso] = (horas[x.proceso] ?? 0) + x.horas;
    }
    return horas;
  }

  /// Puntos de UN ticket. Los anulados no entran: se cortaron a mitad de camino.
  static List<PuntoEtapa> puntosDe({
    required String ticketId,
    required EstadoTicket estado,
    required List<EventoAuditoriaEntity> historial,
    required DateTime ahora,
  }) {
    if (historial.isEmpty || estado == EstadoTicket.anulado) return const [];
    final eventos = [...historial]..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    var horas = _horasPorEtapa(eventos);
    String? abierta;

    // Un registro con fecha futura (reloj mal puesto) impide saber cuánto lleva.
    if (!eventos.last.timestamp.isAfter(ahora)) {
      for (final p in _procesosDe(estado)) {
        final i = _apertura(eventos, p);
        final etiqueta = p.etiquetaDashboard;
        if (i == null || etiqueta == null) continue;
        abierta = etiqueta;
        if (TiemposPorProcesoService.usaEtiquetas(eventos)) {
          // Como si la etapa terminara ahora: la mide el mismo servicio.
          horas = _horasPorEtapa([
            ...eventos,
            EventoAuditoriaEntity(
              accion: '', usuarioNombre: '', usuarioRol: '', timestamp: ahora, proceso: p, hito: HitoProceso.fin),
          ]);
        } else {
          // Ticket antiguo que ya tiene marcas nuevas: lo de antes de la
          // apertura más lo que lleva desde ella.
          final antes = _horasPorEtapa(eventos.sublist(0, i + 1))[etiqueta] ?? 0;
          horas[etiqueta] = antes + ahora.difference(eventos[i].timestamp).inMinutes / 60.0;
        }
        break;
      }
    }

    return [
      for (final e in etapas)
        if (horas[e] != null) PuntoEtapa(ticketId: ticketId, etapa: e, horas: horas[e]!, abierta: e == abierta),
    ];
  }

  /// Columnas del gráfico, en orden del flujo; solo las etapas con puntos.
  static List<EtapaAnalizada> analizar(Iterable<PuntoEtapa> puntos) {
    final porEtapa = <String, List<PuntoEtapa>>{};
    for (final p in puntos) {
      porEtapa.putIfAbsent(p.etapa, () => []).add(p);
    }
    return [
      for (final e in etapas)
        if (porEtapa[e] case final lista?)
          EtapaAnalizada(
            etapa: e,
            puntos: lista,
            medianaHoras: mediana(lista.where((p) => !p.abierta).map((p) => p.horas)),
            cerrados: lista.where((p) => !p.abierta).length,
          ),
    ];
  }

  // ---------------------------------------------------------------------------
  // Aprobación de la orden de venta, entrega y cierre
  // ---------------------------------------------------------------------------

  /// Etapas posteriores a la aprobación de la orden de venta.
  static const Set<EstadoTicket> estadosTrasAprobacion = {
    EstadoTicket.costos, EstadoTicket.compras, EstadoTicket.bodega, EstadoTicket.procesoTrabajo,
    EstadoTicket.validacionFacturacion, EstadoTicket.entrega, EstadoTicket.finalizado,
  };

  /// Etapas en las que el equipo ya pudo salir: el trabajo está terminado.
  static const Set<EstadoTicket> _trabajoTerminado = {
    EstadoTicket.validacionFacturacion, EstadoTicket.entrega, EstadoTicket.finalizado,
  };

  /// Cuándo se registró la orden de venta aprobada por el cliente. Se busca
  /// por el texto: el proceso `aprobacionCliente` también lo usa la solicitud
  /// de modificar la proforma. Si el administrador regresó el ticket a una
  /// etapa anterior y el cliente volvió a aprobar, vale la nueva aprobación.
  /// null si no consta o si hoy está en una etapa anterior a la aprobación.
  static DateTime? fechaAprobacionOV(EstadoTicket estado, List<EventoAuditoriaEntity> historial) {
    if (estado != EstadoTicket.anulado && !estadosTrasAprobacion.contains(estado)) return null;
    final eventos = [...historial]..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    DateTime? aprobacion;
    var regresado = false;
    for (final e in eventos) {
      final a = e.accion.toUpperCase();
      if (a.startsWith('APROBACIÓN COMERCIAL')) {
        if (aprobacion == null || regresado) aprobacion = e.timestamp;
        regresado = false;
      } else if (_regresosAntesDeAprobar.any(a.startsWith)) {
        regresado = true;
      }
    }
    return aprobacion;
  }

  static final List<String> _regresosAntesDeAprobar = [
    for (final e in EstadoTicket.values)
      if (e != EstadoTicket.anulado && !estadosTrasAprobacion.contains(e))
        'ADMIN: CAMBIO FORZADO A "${e.name.toUpperCase()}"',
  ];

  /// Fin del trabajo; los tickets antiguos no traen marca, solo el texto.
  static bool _esFinDeTrabajo(EventoAuditoriaEntity e) {
    if (e.proceso != null) return e.proceso == ProcesoAuditoria.taller && e.hito == HitoProceso.fin;
    final a = e.accion.toUpperCase();
    return a.startsWith('TALLER: EVIDENCIA REGISTRADA') ||
        a.startsWith('EVIDENCIA DE TRABAJO REGISTRADA') ||
        a.startsWith('CIERRE DE TRABAJO');
  }

  /// Cuándo se entregó el equipo: la guía de remisión, nunca antes de terminar
  /// el trabajo (se puede subir en cualquier etapa). Sin guía registrada (ej.
  /// servicio en campo), la finalización. No espera a la factura.
  static DateTime? fechaEntrega(EstadoTicket estado, List<EventoAuditoriaEntity> historial) {
    if (!_trabajoTerminado.contains(estado)) return null;
    final eventos = [...historial]..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    final cierre = fechaFin(estado, eventos);
    final guia = eventos.where((e) {
      final a = e.accion.toUpperCase();
      return a.startsWith('CARGA DE GUÍA') || a.startsWith('CARGA DE GUIA');
    }).firstOrNull?.timestamp;
    if (guia == null || (cierre != null && guia.isAfter(cierre))) return cierre;
    final trabajo = eventos.where(_esFinDeTrabajo).lastOrNull?.timestamp;
    return trabajo != null && trabajo.isAfter(guia) ? trabajo : guia;
  }

  /// Momento en que el ticket se finalizó o se anuló; null si está abierto.
  /// Lo que se registre después (ej. reemplazar un documento) no la mueve.
  static DateTime? fechaFin(EstadoTicket estado, List<EventoAuditoriaEntity> historial) {
    if (historial.isEmpty) return null;
    final eventos = [...historial]..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    if (estado == EstadoTicket.anulado) {
      return (_ultimo(eventos, (e, a) => a.startsWith('ANULACI') || a.startsWith('ADMIN: CAMBIO FORZADO A "ANULADO"')) ??
              eventos.last)
          .timestamp;
    }
    if (estado != EstadoTicket.finalizado) return null;

    final cierre = _ultimo(
        eventos,
        (e, a) =>
            (e.proceso == ProcesoAuditoria.entrega && e.hito == HitoProceso.fin) ||
            (a.startsWith('REVISIÓN COMERCIAL COMPLETADA') && a.contains('TICKET FINALIZADO')) ||
            a.startsWith('ADMIN: CAMBIO FORZADO A "FINALIZADO"') ||
            a.startsWith('CIERRE DE TRABAJO - REPARACIÓN FINALIZADA'));
    if (cierre != null) return cierre.timestamp;

    // Tickets antiguos: se finalizaban al juntar revisión, guía y factura.
    DateTime? primero(bool Function(String a) prueba) =>
        eventos.where((e) => prueba(e.accion.toUpperCase())).firstOrNull?.timestamp;
    final piezas = [
      primero((a) => a.startsWith('REVISIÓN COMERCIAL COMPLETADA')),
      primero((a) => a.startsWith('CARGA DE GUÍA') || a.startsWith('CARGA DE GUIA')),
      primero((a) => a.startsWith('CARGA DE FACTURA')),
    ].nonNulls.toList();
    if (piezas.length == 3) return piezas.reduce((a, b) => a.isAfter(b) ? a : b);
    // Sin marca de cierre: el último registro, como en "Días promedio (ciclo)".
    return eventos.last.timestamp;
  }

  static EventoAuditoriaEntity? _ultimo(
    List<EventoAuditoriaEntity> eventos,
    bool Function(EventoAuditoriaEntity e, String accion) prueba,
  ) =>
      eventos.where((e) => prueba(e, e.accion.toUpperCase())).lastOrNull;

  // ---------------------------------------------------------------------------
  // 2 y 3. Líneas por mes
  // ---------------------------------------------------------------------------

  static DateTime _mes(DateTime f) => DateTime(f.year, f.month);

  static List<DateTime> _meses(DateTime desde, DateTime hasta) => [
        for (var m = _mes(desde); !m.isAfter(hasta); m = DateTime(m.year, m.month + 1)) m,
      ];

  /// Mediana de días desde la aprobación de la orden de venta hasta la
  /// entrega, por mes de entrega. Los meses sin entregas van con valor null.
  static List<ValorMensual> diasParaEntregar(Iterable<CicloTicket> ciclos) {
    final porMes = <DateTime, List<double>>{};
    for (final c in ciclos) {
      final fin = c.fin;
      // Entregado antes de registrar la aprobación: fechas que no sirven.
      if (!c.entregado || fin == null || fin.isBefore(c.aprobacion)) continue;
      porMes.putIfAbsent(_mes(fin), () => []).add(fin.difference(c.aprobacion).inMinutes / 1440.0);
    }
    if (porMes.isEmpty) return const [];
    final meses = porMes.keys.toList()..sort();
    return [
      for (final m in _meses(meses.first, meses.last))
        ValorMensual(mes: m, valor: mediana(porMes[m] ?? const []), tickets: porMes[m]?.length ?? 0),
    ];
  }

  /// Tickets aprobados hasta el fin de cada mes y aún sin entregar ni anular a
  /// esa fecha. El último mes es el actual, contado hasta [ahora].
  static List<ValorMensual> porEntregarAlCierre(Iterable<CicloTicket> ciclos, DateTime ahora) {
    final lista = ciclos.where((c) => !c.aprobacion.isAfter(ahora)).toList();
    if (lista.isEmpty) return const [];
    final primera = lista.map((c) => c.aprobacion).reduce((a, b) => a.isBefore(b) ? a : b);
    return [
      for (final m in _meses(primera, ahora))
        () {
          final limite = DateTime(m.year, m.month + 1);
          final abiertos = lista.where((c) => c.aprobacion.isBefore(limite) && !(c.fin?.isBefore(limite) ?? false)).length;
          return ValorMensual(mes: m, valor: abiertos.toDouble(), tickets: abiertos);
        }(),
    ];
  }
}
