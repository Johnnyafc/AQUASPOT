import 'package:equatable/equatable.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';

enum EtapaTrabajo { antesDeCostos, despuesDeCostos, enProcesoTrabajo, terminado }

class ActividadHoras extends Equatable {
  final String nombre;
  final double horas;

  const ActividadHoras(this.nombre, this.horas);

  @override
  List<Object?> get props => [nombre, horas];
}

class FilaHorasHombre extends Equatable {
  final String id;
  final String equipo;
  final EstadoTicket estado;
  final bool enProcesoTrabajo;
  final bool esMantenimientoInterno;
  final bool esVenta;
  final bool evaluado;
  final double? horasHombre;
  final DateTime? fechaEvaluacion;
  final List<ActividadHoras> actividades;

  const FilaHorasHombre({
    required this.id,
    required this.equipo,
    required this.estado,
    this.enProcesoTrabajo = false,
    this.esMantenimientoInterno = false,
    this.esVenta = false,
    this.evaluado = false,
    this.horasHombre,
    this.fechaEvaluacion,
    this.actividades = const [],
    @Deprecated('Usar enProcesoTrabajo') bool? trabajoIniciado,
  });

  @override
  List<Object?> get props => [
        id,
        equipo,
        estado,
        enProcesoTrabajo,
        esMantenimientoInterno,
        esVenta,
        evaluado,
        horasHombre,
        fechaEvaluacion,
        actividades,
      ];
}

class TotalEtapa extends Equatable {
  final int requerimientos;
  final int conHoras;
  final double horas;
  final double valor;

  const TotalEtapa({
    required this.requerimientos,
    this.conHoras = 0,
    required this.horas,
    required this.valor,
  });

  @override
  List<Object?> get props => [requerimientos, conHoras, horas, valor];
}

class TotalEquipo extends Equatable {
  final String equipo;
  final int requerimientos;
  final double horas;

  const TotalEquipo({
    required this.equipo,
    required this.requerimientos,
    required this.horas,
  });

  @override
  List<Object?> get props => [equipo, requerimientos, horas];
}

class TotalActividad extends Equatable {
  final String nombre;
  final double horas;
  final int requerimientos;

  const TotalActividad({
    required this.nombre,
    required this.horas,
    required this.requerimientos,
  });

  @override
  List<Object?> get props => [nombre, horas, requerimientos];
}

class AvisoCobertura extends Equatable {
  final String equipo;
  final String desdeTicketId;
  final int conHoras;
  final int evaluados;

  const AvisoCobertura({
    required this.equipo,
    required this.desdeTicketId,
    required this.conHoras,
    required this.evaluados,
  });

  @override
  List<Object?> get props => [equipo, desdeTicketId, conHoras, evaluados];
}

class ResumenHorasHombre extends Equatable {
  final double totalHoras;
  final int totalRequerimientos;
  final double valorTotal;
  final int totalConHoras;
  final int ticketsEnFiltro;
  final int evaluadosSinHoras;
  final int sinEvaluar;
  final int ticketsMantenimientoInterno;
  final double horasMantenimientoInterno;
  final Map<EtapaTrabajo, TotalEtapa> etapas;
  final List<TotalEquipo> equipos;
  final List<TotalActividad> actividades;
  final List<AvisoCobertura> avisos;

  const ResumenHorasHombre({
    required this.totalHoras,
    required this.totalRequerimientos,
    required this.valorTotal,
    this.totalConHoras = 0,
    this.ticketsEnFiltro = 0,
    this.evaluadosSinHoras = 0,
    this.sinEvaluar = 0,
    this.ticketsMantenimientoInterno = 0,
    this.horasMantenimientoInterno = 0.0,
    required this.etapas,
    required this.equipos,
    required this.actividades,
    required this.avisos,
  });

  TotalEtapa get porHacer {
    final antes = etapas[EtapaTrabajo.antesDeCostos] ??
        const TotalEtapa(requerimientos: 0, conHoras: 0, horas: 0, valor: 0);
    final despues = etapas[EtapaTrabajo.despuesDeCostos] ??
        const TotalEtapa(requerimientos: 0, conHoras: 0, horas: 0, valor: 0);
    return TotalEtapa(
      requerimientos: antes.requerimientos + despues.requerimientos,
      conHoras: antes.conHoras + despues.conHoras,
      horas: antes.horas + despues.horas,
      valor: antes.valor + despues.valor,
    );
  }

  String? get textoAvisos {
    if (avisos.isEmpty) return null;
    return avisos
        .map((a) =>
            '${a.equipo}: solo suma desde ${a.desdeTicketId} (${a.conHoras} de ${a.evaluados} evaluados)')
        .join('\n');
  }

  @override
  List<Object?> get props => [
        totalHoras,
        totalRequerimientos,
        valorTotal,
        totalConHoras,
        ticketsEnFiltro,
        evaluadosSinHoras,
        sinEvaluar,
        ticketsMantenimientoInterno,
        horasMantenimientoInterno,
        etapas,
        equipos,
        actividades,
        avisos,
      ];
}
