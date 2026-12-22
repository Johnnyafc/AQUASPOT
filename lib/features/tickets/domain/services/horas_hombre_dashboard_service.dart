import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/tickets/domain/constant/tarifa_mano_obra.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/horas_hombre_dashboard_entity.dart';

class HorasHombreDashboardService {
  static EtapaTrabajo? etapaDe(EstadoTicket e, {required bool enProcesoTrabajo}) {
    if (e == EstadoTicket.anulado) return null;
    switch (e) {
      case EstadoTicket.validacionFacturacion:
      case EstadoTicket.entrega:
      case EstadoTicket.finalizado:
        return EtapaTrabajo.terminado;
      case EstadoTicket.procesoTrabajo:
        return EtapaTrabajo.enProcesoTrabajo;
      case EstadoTicket.costos:
      case EstadoTicket.compras:
      case EstadoTicket.bodega:
        return enProcesoTrabajo
            ? EtapaTrabajo.enProcesoTrabajo
            : EtapaTrabajo.despuesDeCostos;
      case EstadoTicket.creado:
      case EstadoTicket.enCamino:
      case EstadoTicket.recepcionFisica:
      case EstadoTicket.revisionGarantia:
      case EstadoTicket.cotizandoRepuesto:
      case EstadoTicket.comercial:
      case EstadoTicket.cotizado:
        return enProcesoTrabajo
            ? EtapaTrabajo.enProcesoTrabajo
            : EtapaTrabajo.antesDeCostos;
      case EstadoTicket.anulado:
        return null;
    }
  }

  static String textoHorasTotales(ResumenHorasHombre r) {
    if (r.ticketsEnFiltro == 0) return 'No hay tickets en el filtro actual.';
    final hStr = r.totalHoras.toStringAsFixed(1);
    final tConHoras = r.totalConHoras == 1
        ? '1 ticket que tiene horas-hombre'
        : '${r.totalConHoras} tickets que tienen horas-hombre';
    final tEnFiltro = r.ticketsEnFiltro == 1
        ? '1 ticket'
        : '${r.ticketsEnFiltro} tickets';
    final otros = r.ticketsEnFiltro - r.totalConHoras;
    final parteOtros = otros > 0
        ? ' Los otros $otros no tienen horas: ${r.evaluadosSinHoras} evaluados antes del Plan Maestro y ${r.sinEvaluar} aun sin evaluar.'
        : '';
    return '$hStr h corresponden a $tConHoras, de $tEnFiltro en el filtro.$parteOtros Son horas del Plan Maestro, no horas realmente trabajadas.';
  }

  static String textoHorasEtapa(TotalEtapa e) {
    if (e.requerimientos == 0) return 'No hay tickets en esta etapa.';
    final hStr = e.horas.toStringAsFixed(1);
    final ticketsStr = e.conHoras == 1 ? '1 ticket' : '${e.conHoras} tickets';
    final base = '$hStr h = suma de $ticketsStr con horas-hombre.';
    if (e.requerimientos > e.conHoras) {
      final faltan = e.requerimientos - e.conHoras;
      return '$base Los otros $faltan de esta etapa no tienen horas registradas.';
    }
    return base;
  }

  static String textoHorasEquipo(TotalEquipo e) {
    final ticketsStr =
        e.requerimientos == 1 ? '1 ticket' : '${e.requerimientos} tickets';
    return '${e.horas.toStringAsFixed(1)} h de $ticketsStr con horas-hombre.';
  }

  static String textoHorasActividad(TotalActividad a) {
    final ticketsStr =
        a.requerimientos == 1 ? '1 ticket' : '${a.requerimientos} tickets';
    return '${a.horas.toStringAsFixed(1)} h de $ticketsStr con horas-hombre.';
  }

  static String textoValor(ResumenHorasHombre r) {
    final tarifa = TarifaManoObra.precioHoraCotizado.toInt();
    final ticketsStr = r.ticketsMantenimientoInterno == 1
        ? '1 ticket'
        : '${r.ticketsMantenimientoInterno} tickets';
    final horasStr = r.horasMantenimientoInterno.toStringAsFixed(1);
    return 'Horas x \$$tarifa por hora. No incluye $ticketsStr de mantenimiento interno ($horasStr h).';
  }

  static ResumenHorasHombre calcular({
    required List<FilaHorasHombre> filtradas,
    required List<FilaHorasHombre> todas,
    double tarifa = TarifaManoObra.precioHoraCotizado,
  }) {
    double totalHoras = 0.0;
    double valorTotal = 0.0;
    int totalConHoras = 0;
    int evaluadosSinHoras = 0;
    int sinEvaluar = 0;
    int ticketsMantenimientoInterno = 0;
    double horasMantenimientoInterno = 0.0;

    final Map<EtapaTrabajo, int> etapasReq = {
      for (final e in EtapaTrabajo.values) e: 0,
    };
    final Map<EtapaTrabajo, int> etapasConHoras = {
      for (final e in EtapaTrabajo.values) e: 0,
    };
    final Map<EtapaTrabajo, double> etapasHoras = {
      for (final e in EtapaTrabajo.values) e: 0.0,
    };
    final Map<EtapaTrabajo, double> etapasValor = {
      for (final e in EtapaTrabajo.values) e: 0.0,
    };

    final Map<String, int> equiposReq = {};
    final Map<String, double> equiposHoras = {};
    final Map<String, _ActividadAcumulada> mapActividades = {};

    for (final f in filtradas) {
      if (f.esVenta) continue;
      if (f.estado == EstadoTicket.anulado) continue;

      final etapa = etapaDe(f.estado, enProcesoTrabajo: f.enProcesoTrabajo);
      if (etapa == null) continue;

      etapasReq[etapa] = etapasReq[etapa]! + 1;

      final bool tieneHoras =
          f.evaluado && f.horasHombre != null && f.horasHombre! > 0;

      if (tieneHoras) {
        final horas = f.horasHombre!;
        final valor = f.esMantenimientoInterno ? 0.0 : (horas * tarifa);

        totalHoras += horas;
        valorTotal += valor;
        totalConHoras++;

        etapasConHoras[etapa] = etapasConHoras[etapa]! + 1;
        etapasHoras[etapa] = etapasHoras[etapa]! + horas;
        etapasValor[etapa] = etapasValor[etapa]! + valor;

        if (f.esMantenimientoInterno) {
          ticketsMantenimientoInterno++;
          horasMantenimientoInterno += horas;
        }

        equiposReq[f.equipo] = (equiposReq[f.equipo] ?? 0) + 1;
        equiposHoras[f.equipo] = (equiposHoras[f.equipo] ?? 0.0) + horas;

        for (final act in f.actividades) {
          if (act.horas <= 0) continue;
          final key = act.nombre.trim().toLowerCase();
          if (key.isEmpty) continue;
          final entry = mapActividades.putIfAbsent(
            key,
            () => _ActividadAcumulada(act.nombre.trim()),
          );
          entry.horas += act.horas;
          entry.ticketIds.add(f.id);
        }
      } else {
        if (f.evaluado) {
          evaluadosSinHoras++;
        } else {
          sinEvaluar++;
        }
      }
    }

    final int totalRequerimientos =
        etapasReq.values.fold(0, (sum, count) => sum + count);
    final int ticketsEnFiltro = totalRequerimientos;

    final Map<EtapaTrabajo, TotalEtapa> etapas = {
      for (final e in EtapaTrabajo.values)
        e: TotalEtapa(
          requerimientos: etapasReq[e]!,
          conHoras: etapasConHoras[e]!,
          horas: etapasHoras[e]!,
          valor: etapasValor[e]!,
        ),
    };

    final equipos = equiposHoras.keys.map((equipo) {
      return TotalEquipo(
        equipo: equipo,
        requerimientos: equiposReq[equipo] ?? 0,
        horas: equiposHoras[equipo] ?? 0.0,
      );
    }).toList()
      ..sort((a, b) {
        final cmp = b.horas.compareTo(a.horas);
        if (cmp != 0) return cmp;
        return a.equipo.compareTo(b.equipo);
      });

    final actividades = mapActividades.values.map((a) {
      return TotalActividad(
        nombre: a.displayNombre,
        horas: a.horas,
        requerimientos: a.ticketIds.length,
      );
    }).toList()
      ..sort((a, b) {
        final cmp = b.horas.compareTo(a.horas);
        if (cmp != 0) return cmp;
        return a.nombre.compareTo(b.nombre);
      });

    final top8Actividades = actividades.take(8).toList();

    // Avisos de cobertura por equipo presente en filtradas
    final equiposEnFiltro =
        filtradas.map((f) => f.equipo).toSet().toList()..sort();
    final List<AvisoCobertura> avisos = [];

    for (final equipo in equiposEnFiltro) {
      final filasEquipo = filtradas
          .where((f) =>
              f.equipo == equipo &&
              !f.esVenta &&
              f.estado != EstadoTicket.anulado &&
              f.evaluado)
          .toList();
      final evaluados = filasEquipo.length;
      final conHoras = filasEquipo
          .where((f) => f.horasHombre != null && f.horasHombre! > 0)
          .length;

      if (evaluados > 0 && conHoras < evaluados) {
        final candidatos = todas
            .where((t) =>
                t.equipo == equipo &&
                !t.esVenta &&
                t.estado != EstadoTicket.anulado &&
                t.horasHombre != null &&
                t.horasHombre! > 0)
            .toList();

        if (candidatos.isNotEmpty) {
          candidatos.sort((a, b) {
            if (a.fechaEvaluacion != null && b.fechaEvaluacion != null) {
              final cmp = a.fechaEvaluacion!.compareTo(b.fechaEvaluacion!);
              if (cmp != 0) return cmp;
            } else if (a.fechaEvaluacion != null && b.fechaEvaluacion == null) {
              return -1;
            } else if (a.fechaEvaluacion == null && b.fechaEvaluacion != null) {
              return 1;
            }
            return a.id.compareTo(b.id);
          });

          avisos.add(
            AvisoCobertura(
              equipo: equipo,
              desdeTicketId: candidatos.first.id,
              conHoras: conHoras,
              evaluados: evaluados,
            ),
          );
        }
      }
    }

    return ResumenHorasHombre(
      totalHoras: totalHoras,
      totalRequerimientos: totalRequerimientos,
      valorTotal: valorTotal,
      totalConHoras: totalConHoras,
      ticketsEnFiltro: ticketsEnFiltro,
      evaluadosSinHoras: evaluadosSinHoras,
      sinEvaluar: sinEvaluar,
      ticketsMantenimientoInterno: ticketsMantenimientoInterno,
      horasMantenimientoInterno: horasMantenimientoInterno,
      etapas: etapas,
      equipos: equipos,
      actividades: top8Actividades,
      avisos: avisos,
    );
  }
}

class _ActividadAcumulada {
  final String displayNombre;
  double horas = 0.0;
  final Set<String> ticketIds = {};

  _ActividadAcumulada(this.displayNombre);
}
