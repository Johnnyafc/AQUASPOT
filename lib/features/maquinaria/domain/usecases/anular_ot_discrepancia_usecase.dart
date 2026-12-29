// lib/features/maquinaria/domain/usecases/anular_ot_discrepancia_usecase.dart
//
// Anula la OT que nació de una discrepancia (la rechazó el supervisor, o el reporte no
// pudo guardarse). Si la OT ya estaba anulada no hace nada, así un reintento es seguro.

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/enum/proceso_auditoria.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evento_auditoria_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/ticket_repository.dart';

class AnularOtDiscrepanciaUseCase {
  final ITicketRepository tickets;

  const AnularOtDiscrepanciaUseCase(this.tickets);

  Future<Either<Failure, void>> call(
    String ticketId, {
    required String motivo,
    required String usuarioNombre,
    required String rol,
    DateTime? ahora,
  }) async {
    final momento = ahora ?? DateTime.now();
    final leido = await tickets.obtenerTicketPorId(ticketId);
    return leido.fold<Future<Either<Failure, void>>>(
      (f) async => Left(f),
      (ticket) {
        if (ticket.estadoActual == EstadoTicket.anulado) return Future.value(const Right(null));
        final anulado = ticket.copyWith(
          estadoActual: EstadoTicket.anulado,
          historialEventos: [
            ...ticket.historialEventos,
            EventoAuditoriaEntity(
              accion: 'ANULACIÓN DE OT: $motivo',
              usuarioNombre: usuarioNombre,
              usuarioRol: rol.toUpperCase(),
              timestamp: momento,
              proceso: ProcesoAuditoria.otro,
              hito: HitoProceso.fin,
            ),
          ],
        );
        return tickets.anularTicketConLiberacionReserva(ticket: anulado);
      },
    );
  }
}
