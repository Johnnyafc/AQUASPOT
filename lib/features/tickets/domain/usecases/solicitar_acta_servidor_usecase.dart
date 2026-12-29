// lib/features/tickets/domain/usecases/solicitar_acta_servidor_usecase.dart

import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/ticket_entity.dart';
import '../repositories/ticket_repository.dart';

/// Vuelve a pedir al servidor un acta que falló o no llegó, con las mismas
/// fotos y la misma fecha. Escribe solo ese campo, nunca el ticket completo.
class SolicitarActaServidorUseCase {
  final ITicketRepository repository;
  const SolicitarActaServidorUseCase(this.repository);

  Future<Either<Failure, TicketEntity>> call(TicketEntity ticket, {DateTime? ahora}) async {
    final anterior = ticket.solicitudActa;
    if (anterior == null) return const Left(ValidationFailure('Este ticket no tiene un acta pendiente.'));
    return repository.actualizarCampos(ticket.id, {
      'solicitudActa': {
        'id': '${(ahora ?? DateTime.now()).millisecondsSinceEpoch}',
        'fecha': anterior.fecha,
        'fotosUrls': anterior.fotosUrls,
      },
    });
  }
}
