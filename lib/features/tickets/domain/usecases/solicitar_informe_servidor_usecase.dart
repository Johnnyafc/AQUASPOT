// lib/features/tickets/domain/usecases/solicitar_informe_servidor_usecase.dart

import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/ticket_entity.dart';
import '../repositories/ticket_repository.dart';
import '../services/informe_tecnico_service.dart';

/// Vuelve a pedir al servidor un informe que falló o no llegó, con los mismos
/// datos: solo cambia el id del pedido, nunca escribe el ticket completo.
class SolicitarInformeServidorUseCase {
  final ITicketRepository repository;
  const SolicitarInformeServidorUseCase(this.repository);

  Future<Either<Failure, TicketEntity>> call(TicketEntity ticket, {DateTime? ahora}) async {
    if (ticket.solicitudInforme == null) {
      return const Left(ValidationFailure('Este ticket no tiene un informe pendiente.'));
    }
    return repository.actualizarCampos(ticket.id, {'solicitudInforme.id': InformeTecnicoService.nuevoId(ahora)});
  }
}
