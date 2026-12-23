// lib/features/tickets/domain/usecases/dar_de_baja_componente_usecase.dart
//
// Da de baja un componente reportado desde una inspección de maquinaria, en la
// Evaluación Técnica de la OT. Solo mientras la OT sigue en recepción física
// (antes de confirmar la evaluación). Guarda la baja en el origen de la OT y
// deja el evento en la auditoría. Dominio puro: sin Flutter ni Firebase.

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/enum/proceso_auditoria.dart';
import 'package:aquaspot_postventa/core/enum/rol_usuario.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evento_auditoria_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/origen_inspeccion.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/ticket_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/origen_inspeccion_service.dart';

class DarDeBajaComponenteUseCase {
  final ITicketRepository repository;

  DarDeBajaComponenteUseCase(this.repository);

  Future<Either<Failure, OrigenInspeccion>> call(
    TicketEntity ticket, {
    required String itemId,
    required String movimientoId,
    required MotivoBajaComponente motivo,
    String nota = '',
    required String usuarioNombre,
    required RolUsuario rol,
    DateTime? ahora,
  }) async {
    final origen = ticket.mantenimientoInterno?.origenInspeccion;
    if (origen == null) {
      return const Left(ValidationFailure('Este requerimiento no nace de una inspección.'));
    }
    if (ticket.estadoActual != EstadoTicket.recepcionFisica) {
      return const Left(ValidationFailure('Solo se puede dar de baja antes de confirmar la evaluación.'));
    }
    final notaLimpia = nota.trim();
    if (motivo == MotivoBajaComponente.otro && notaLimpia.isEmpty) {
      return const Left(ValidationFailure('Escribe el motivo de la baja.'));
    }
    final momento = ahora ?? DateTime.now();
    final baja = BajaComponente(
      motivo: motivo,
      nota: notaLimpia,
      porNombre: usuarioNombre,
      fecha: momento,
    );
    final nuevoOrigen = OrigenInspeccionService.darDeBaja(
      origen,
      itemId: itemId,
      movimientoId: movimientoId,
      baja: baja,
    );
    // Si el origen no cambió, el componente no existe o ya tenía baja.
    if (nuevoOrigen == origen) {
      return const Left(ValidationFailure('El componente ya no está vigente.'));
    }
    final componente = origen.componentes.firstWhere(
      (c) => c.itemId == itemId && c.movimientoId == movimientoId,
    );
    final detalleNota = notaLimpia.isEmpty ? '' : ' — $notaLimpia';
    final evento = EventoAuditoriaEntity(
      accion: 'BAJA DE COMPONENTE: ${componente.nombre} (${componente.movimientoCodigo}) '
          '— Motivo: ${motivo.etiqueta}$detalleNota',
      usuarioNombre: usuarioNombre,
      usuarioRol: rol.name,
      timestamp: momento,
      proceso: ProcesoAuditoria.evaluacion,
      hito: HitoProceso.avance,
    );
    final guardado = await repository.actualizarOrigenInspeccion(ticket.id, nuevoOrigen, evento);
    return guardado.fold<Either<Failure, OrigenInspeccion>>(
      (falla) => Left(falla),
      (_) => Right(nuevoOrigen),
    );
  }
}
