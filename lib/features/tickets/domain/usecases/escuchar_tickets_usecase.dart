import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/ticket_entity.dart';
import '../repositories/ticket_repository.dart';

/// Todos los requerimientos en tiempo real. Cada bandeja filtra lo suyo (el
/// segmento, con `VisibilidadSegmentoService`).
class EscucharTicketsUseCase {
  final ITicketRepository repository;

  EscucharTicketsUseCase(this.repository);

  Stream<Either<Failure, List<TicketEntity>>> call() => repository.escucharTickets();
}
