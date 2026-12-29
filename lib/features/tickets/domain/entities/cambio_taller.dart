// lib/features/tickets/domain/entities/cambio_taller.dart
//
// 🔧 Lo que el taller cambia de un ticket, calculado sobre el ticket ACTUAL
// (releído dentro de la transacción). Solo se guarda lo que no es null. Si no
// se puede aplicar, se lanza CambioDespachoRechazado (ver cambio_despacho.dart).

import '../../../../core/enum/ticket_enums.dart';
import '../../../fallas/domain/entities/metrica_falla_entity.dart';
import 'evento_auditoria_entity.dart';
import 'evidencia_trabajo_entity.dart';
import 'orden_recepcion_repuestos_entity.dart';
import 'tiempos_operativos_entity.dart';

/// Diagnóstico de fallas con el sello de su ronda de revisión.
typedef DiagnosticoConRonda = ({List<DiagnosticoFallaEntity> fallas, int? ronda});

class CambioTaller {
  final List<OrdenRecepcionRepuestosEntity>? ordenes;

  /// Supervisor que certificó los materiales en taller, y cuándo.
  final ({String supervisor, DateTime fecha})? materialesValidados;

  /// true = el trabajo físico empezó.
  final bool iniciaTrabajo;
  final TiemposOperativosEntity? tiempos;
  final EvidenciaTrabajoEntity? evidencia;
  final List<String>? tecnicos;
  final DiagnosticoConRonda? diagnostico;
  final String? urlInformeTecnico;
  final EstadoTicket? estadoNuevo;
  final EventoAuditoriaEntity? evento;

  const CambioTaller({
    this.ordenes,
    this.materialesValidados,
    this.iniciaTrabajo = false,
    this.tiempos,
    this.evidencia,
    this.tecnicos,
    this.diagnostico,
    this.urlInformeTecnico,
    this.estadoNuevo,
    this.evento,
  });
}
