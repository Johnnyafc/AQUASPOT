// lib/features/tickets/domain/usecases/anular_requerimiento_inspeccion_usecase.dart
//
// Anula el requerimiento de una OT que nace de una inspección de maquinaria,
// por el supervisor, solo mientras la OT sigue en recepción física (antes de
// confirmar la evaluación). No pasa por AnularTicketEvent: la OT aún no tiene
// reserva de stock. Deja el motivo en la auditoría. Dominio puro.

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/enum/proceso_auditoria.dart';
import 'package:aquaspot_postventa/core/enum/rol_usuario.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evento_auditoria_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/origen_inspeccion.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/ticket_repository.dart';

class AnularRequerimientoInspeccionUseCase {
  final ITicketRepository repository;

  AnularRequerimientoInspeccionUseCase(this.repository);

  Future<Either<Failure, TicketEntity>> call(
    TicketEntity ticket, {
    required MotivoBajaComponente motivo,
    String nota = '',
    required String usuarioNombre,
    required RolUsuario rol,
    DateTime? ahora,
  }) async {
    if (ticket.mantenimientoInterno?.origenInspeccion == null) {
      return const Left(ValidationFailure('Este requerimiento no nace de una inspección.'));
    }
    if (ticket.estadoActual != EstadoTicket.recepcionFisica) {
      return const Left(ValidationFailure('Solo se puede anular antes de confirmar la evaluación.'));
    }
    final notaLimpia = nota.trim();
    if (motivo == MotivoBajaComponente.otro && notaLimpia.isEmpty) {
      return const Left(ValidationFailure('Escribe el motivo de la anulación.'));
    }
    final detalleNota = notaLimpia.isEmpty ? '' : ' — $notaLimpia';
    final evento = EventoAuditoriaEntity(
      accion: 'ANULACIÓN DE REQUERIMIENTO DE INSPECCIÓN — Motivo: ${motivo.etiqueta}$detalleNota',
      usuarioNombre: usuarioNombre,
      usuarioRol: rol.name,
      timestamp: ahora ?? DateTime.now(),
      proceso: ProcesoAuditoria.evaluacion,
      hito: HitoProceso.fin,
    );
    final anulado = ticket.copyWith(
      estadoActual: EstadoTicket.anulado,
      historialEventos: [...ticket.historialEventos, evento],
    );
    return repository.actualizarTicket(anulado);
  }
}
