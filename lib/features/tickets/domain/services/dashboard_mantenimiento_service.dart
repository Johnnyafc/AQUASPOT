// lib/features/tickets/domain/services/dashboard_mantenimiento_service.dart
//
// 🛠️ Números del dashboard de Mantenimiento interno. Nunca usa cliente,
// contacto ni proyecto (regla 12). Las órdenes anuladas quedan fuera de todo.

import '../../../../core/enum/ticket_enums.dart';
import '../entities/item_despacho_bodega_entity.dart';
import '../entities/mantenimiento_interno_entity.dart';
import '../entities/ticket_entity.dart';
import 'analisis_tiempos_dashboard_service.dart';
import 'periodo_dashboard_service.dart';

class MaquinaDash {
  /// null = órdenes sin serie ni placa.
  final String? serie;
  final String tipo;
  final int correctivas;
  final int preventivas;
  final double? horasHombre;
  final double? diasReparacion;
  final double? diasEntreFallas;
  const MaquinaDash({
    required this.serie,
    required this.tipo,
    required this.correctivas,
    required this.preventivas,
    this.horasHombre,
    this.diasReparacion,
    this.diasEntreFallas,
  });
}

/// Máquina que se puede elegir en el filtro.
class OpcionMaquina {
  final String clave;
  final String serie;
  final String tipo;
  const OpcionMaquina(this.clave, this.serie, this.tipo);
}

class ActividadDash {
  final String nombre;
  final int veces;
  const ActividadDash(this.nombre, this.veces);
}

class RepuestoUsadoDash {
  final String nombre;
  final double usados;
  final int vecesQueFalto;
  const RepuestoUsadoDash(this.nombre, this.usados, this.vecesQueFalto);
}

class OrdenAbiertaDash {
  final String id;
  final String maquina;
  final String etapa;
  final int? dias;
  const OrdenAbiertaDash(this.id, this.maquina, this.etapa, this.dias);
}

class DatosDashboardMantenimiento {
  final int total;
  final int correctivas;
  final int preventivas;
  final double? diasReparacion;
  final int reparacionesMedidas;
  final double? diasEntreFallas;
  final int intervalosMedidos;
  final List<MaquinaDash> maquinas;
  final int correctivasSinSerie;
  final List<ActividadDash> actividades;
  final List<EtapaPromedio> etapas;
  final List<RepuestoUsadoDash> repuestos;
  final List<ParMensual> porMes;
  final List<OrdenAbiertaDash> abiertas;

  const DatosDashboardMantenimiento({
    required this.total,
    required this.correctivas,
    required this.preventivas,
    required this.diasReparacion,
    required this.reparacionesMedidas,
    required this.diasEntreFallas,
    required this.intervalosMedidos,
    required this.maquinas,
    required this.correctivasSinSerie,
    required this.actividades,
    required this.etapas,
    required this.repuestos,
    required this.porMes,
    required this.abiertas,
  });

  double? get porcentajeCorrectivas => total == 0 ? null : correctivas * 100 / total;

  /// Máquinas identificadas con al menos una correctiva, la que más falla primero.
  List<MaquinaDash> get queFallan => maquinas.where((m) => m.serie != null && m.correctivas > 0).toList();
}

class DashboardMantenimientoService {
  DashboardMantenimientoService._();

  static Iterable<_Orden> _ordenes(Iterable<TicketEntity> tickets, TipoActivoMantenimiento? tipo) => tickets
      .where((t) =>
          t.esMantenimientoInterno &&
          t.mantenimientoInterno != null &&
          t.estadoActual != EstadoTicket.anulado &&
          (tipo == null || t.mantenimientoInterno!.tipoActivo == tipo))
      .map(_Orden.new);

  /// Máquinas con serie o placa de todo el historial, por serie: así la
  /// elegida no desaparece de la lista al cambiar el periodo.
  static List<OpcionMaquina> maquinasDe(Iterable<TicketEntity> tickets, {TipoActivoMantenimiento? tipo}) {
    final porClave = <String, OpcionMaquina>{
      for (final o in _ordenes(tickets, tipo))
        if (o.serie != null) o.clave: OpcionMaquina(o.clave, o.serie!, o.tipo),
    };
    return porClave.values.toList()
      ..sort((a, b) {
        final c = a.serie.compareTo(b.serie);
        return c != 0 ? c : a.tipo.compareTo(b.tipo);
      });
  }

  /// [maquina]: clave de una [OpcionMaquina]; null = todas.
  static DatosDashboardMantenimiento calcular(
    Iterable<TicketEntity> tickets, {
    TipoActivoMantenimiento? tipo,
    String? maquina,
    PeriodoDashboard periodo = PeriodoDashboard.doce,
    required DateTime ahora,
  }) {
    final ordenes = _ordenes(tickets, tipo)
        .where((o) => (maquina == null || o.clave == maquina) && PeriodoDashboardService.entra(o.creada, periodo, ahora))
        .toList();
    final correctivas = ordenes.where((o) => o.correctiva).toList();
    final reparaciones = _reparaciones(correctivas);
    final entre = _entreFallas(correctivas);

    return DatosDashboardMantenimiento(
      total: ordenes.length,
      correctivas: correctivas.length,
      preventivas: ordenes.length - correctivas.length,
      diasReparacion: PeriodoDashboardService.promedio(reparaciones),
      reparacionesMedidas: reparaciones.length,
      diasEntreFallas: PeriodoDashboardService.promedio(entre),
      intervalosMedidos: entre.length,
      maquinas: _maquinas(ordenes),
      correctivasSinSerie: correctivas.where((o) => o.serie == null).length,
      actividades: _actividades(correctivas),
      etapas: PeriodoDashboardService.porEtapa(ordenes.where((o) => o.terminada).map((o) => o.ticket)),
      repuestos: _repuestos(ordenes),
      porMes: PeriodoDashboardService.porMes(
        primeros: correctivas.map((o) => o.creada).nonNulls,
        segundos: ordenes.where((o) => !o.correctiva).map((o) => o.creada).nonNulls,
        periodo: periodo,
        ahora: ahora,
      ),
      abiertas: _abiertas(ordenes, ahora),
    );
  }

  /// Serie o placa escrita en el requerimiento; null si no la tiene.
  static String? serieDe(TicketEntity t) {
    for (final v in [t.mantenimientoInterno?.placa, t.numeroSerie]) {
      final s = (v ?? '').trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
      if (s.isNotEmpty && !const {'NO ESPECIFICADA', 'S/N', 'SN', 'N/A', '-', '—'}.contains(s)) return s;
    }
    return null;
  }

  /// Compras y Bodega actualizan el stock guardado cuando el repuesto llega;
  /// por eso también cuenta como faltante el que Compras marcó como recibido.
  static bool falto(ItemDespachoBodegaEntity i) =>
      i.fechaValidadoCompras != null || i.stockDisponibleAlEvaluar + i.cantidadDespachada < i.cantidadSolicitada;

  static List<double> _reparaciones(Iterable<_Orden> correctivas) => [
        for (final o in correctivas)
          if (o.creada != null && o.fin != null) PeriodoDashboardService.dias(o.creada!, o.fin!),
      ];

  /// Días entre correctivas consecutivas de la misma máquina.
  static List<double> _entreFallas(Iterable<_Orden> correctivas) {
    final porMaquina = <String, List<DateTime>>{};
    for (final o in correctivas) {
      if (o.serie == null || o.creada == null) continue;
      porMaquina.putIfAbsent(o.clave, () => []).add(o.creada!);
    }
    return [
      for (final fechas in porMaquina.values.map((f) => f..sort()))
        for (var i = 1; i < fechas.length; i++) PeriodoDashboardService.dias(fechas[i - 1], fechas[i]),
    ];
  }

  static List<MaquinaDash> _maquinas(List<_Orden> ordenes) {
    final grupos = <String, List<_Orden>>{};
    for (final o in ordenes) {
      grupos.putIfAbsent(o.clave, () => []).add(o);
    }
    final lista = [
      for (final g in grupos.values)
        () {
          final c = g.where((o) => o.correctiva).toList();
          final horas = g.map((o) => o.ticket.evaluacionTecnica?.totalHorasHombre).nonNulls;
          return MaquinaDash(
            serie: g.first.serie,
            tipo: g.first.tipo,
            correctivas: c.length,
            preventivas: g.length - c.length,
            horasHombre: horas.isEmpty ? null : horas.reduce((a, b) => a + b),
            diasReparacion: PeriodoDashboardService.promedio(_reparaciones(c)),
            diasEntreFallas: PeriodoDashboardService.promedio(_entreFallas(c)),
          );
        }(),
    ];
    return lista
      ..sort((a, b) {
        final c = b.correctivas.compareTo(a.correctivas);
        return c != 0 ? c : (a.serie ?? '~').compareTo(b.serie ?? '~');
      });
  }

  /// En cuántas correctivas se hizo cada actividad.
  static List<ActividadDash> _actividades(List<_Orden> correctivas) {
    final nombres = <String, String>{};
    final veces = <String, int>{};
    for (final o in correctivas) {
      final vistas = <String>{};
      for (final a in o.ticket.evaluacionTecnica?.actividades ?? const []) {
        final clave = PeriodoDashboardService.claveDe(a.codigo, a.nombre);
        if (clave == null || !vistas.add(clave)) continue;
        final nombre = a.nombre.trim();
        nombres.putIfAbsent(clave, () => nombre.isEmpty ? a.codigo.trim() : nombre);
        veces[clave] = (veces[clave] ?? 0) + 1;
      }
    }
    return [for (final e in veces.entries) ActividadDash(nombres[e.key]!, e.value)]
      ..sort((a, b) {
        final c = b.veces.compareTo(a.veces);
        return c != 0 ? c : a.nombre.compareTo(b.nombre);
      });
  }

  static List<RepuestoUsadoDash> _repuestos(List<_Orden> ordenes) {
    final nombres = <String, String>{};
    final usados = <String, double>{};
    final faltas = <String, int>{};
    for (final o in ordenes) {
      final faltaron = <String>{};
      for (final i in o.ticket.itemsDespachoBodega) {
        final clave = PeriodoDashboardService.claveDe(i.codigo, i.descripcion);
        if (clave == null) continue;
        final nombre = i.descripcion.trim();
        nombres.putIfAbsent(clave, () => nombre.isEmpty ? i.codigo.trim() : nombre);
        usados[clave] = (usados[clave] ?? 0) + (i.cantidadDespachada > 0 ? i.cantidadDespachada : i.cantidadSolicitada);
        if (falto(i) && faltaron.add(clave)) faltas[clave] = (faltas[clave] ?? 0) + 1;
      }
    }
    return [for (final e in usados.entries) RepuestoUsadoDash(nombres[e.key]!, e.value, faltas[e.key] ?? 0)]
      ..sort((a, b) {
        final c = b.usados.compareTo(a.usados);
        return c != 0 ? c : a.nombre.compareTo(b.nombre);
      });
  }

  static List<OrdenAbiertaDash> _abiertas(List<_Orden> ordenes, DateTime ahora) => [
        for (final o in ordenes)
          if (!o.terminada)
            OrdenAbiertaDash(
              o.ticket.id,
              o.serie ?? o.tipo,
              o.ticket.estadoActual.nombreLegible,
              o.creada == null ? null : ahora.difference(o.creada!).inDays,
            ),
      ]..sort((a, b) {
          final c = (b.dias ?? -1).compareTo(a.dias ?? -1);
          return c != 0 ? c : a.id.compareTo(b.id);
        });
}

class _Orden {
  final TicketEntity ticket;
  final DateTime? creada;
  final DateTime? fin;
  final String? serie;

  _Orden(this.ticket)
      : creada = PeriodoDashboardService.creacion(ticket),
        serie = DashboardMantenimientoService.serieDe(ticket),
        fin = _fin(ticket);

  bool get correctiva => ticket.mantenimientoInterno!.tipoMantenimiento == TipoMantenimiento.correctivo;
  bool get terminada => ticket.estadoActual == EstadoTicket.finalizado;
  String get tipo => ticket.mantenimientoInterno!.tipoActivo.etiqueta;

  /// El tipo va en la clave: dos máquinas distintas pueden repetir la serie.
  String get clave => '$tipo|${serie ?? ''}';

  /// La orden termina al registrar la evidencia del trabajo.
  static DateTime? _fin(TicketEntity t) {
    if (t.estadoActual != EstadoTicket.finalizado) return null;
    return PeriodoDashboardService.eventosEnOrden(t)
            .where((e) => e.accion.toUpperCase().contains('MANTENIMIENTO INTERNO FINALIZADO'))
            .lastOrNull
            ?.timestamp ??
        AnalisisTiemposDashboardService.fechaFin(t.estadoActual, t.historialEventos);
  }
}
