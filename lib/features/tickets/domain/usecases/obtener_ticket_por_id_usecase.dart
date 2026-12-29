// lib/features/tickets/domain/usecases/obtener_ticket_por_id_usecase.dart
//
// Lee UN ticket tal como está hoy en el servidor. Sirve para no decidir con la copia que
// la pantalla guardó en memoria cuando alguien (otra pestaña, otro usuario) ya cambió el
// ticket, por ejemplo validando un despacho.

import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/ticket_entity.dart';
import '../repositories/ticket_repository.dart';

class ObtenerTicketPorIdUseCase {
  final ITicketRepository repository;

  ObtenerTicketPorIdUseCase(this.repository);

  Future<Either<Failure, TicketEntity>> call(String ticketId) =>
      repository.obtenerTicketPorId(ticketId);
}
