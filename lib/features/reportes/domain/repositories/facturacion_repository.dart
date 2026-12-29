// lib/features/reportes/domain/repositories/facturacion_repository.dart
import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/facturacion_ticket_entity.dart';

abstract class FacturacionRepository {
  Future<Either<Failure, List<FacturacionTicketEntity>>> obtenerTodos();
}
