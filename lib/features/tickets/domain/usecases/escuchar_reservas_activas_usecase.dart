import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/reserva_ticket_entity.dart';
import '../repositories/ticket_repository.dart';
import '../services/reservas_activas_service.dart';

/// Reservas activas por código (quién apartó qué y cuándo), en tiempo real.
/// Sirve para repartir el stock por orden de llegada.
class EscucharReservasActivasUseCase {
  final ITicketRepository repository;

  EscucharReservasActivasUseCase(this.repository);

  Stream<Either<Failure, Map<String, List<ReservaTicket>>>> call() =>
      repository.escucharTicketsActivos().map((r) => r.map(ReservasActivasService.porCodigo));
}
