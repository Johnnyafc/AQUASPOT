// lib/features/reportes/domain/usecases/obtener_facturacion_usecase.dart
import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/facturacion_ticket_entity.dart';
import '../repositories/facturacion_repository.dart';

class ObtenerFacturacionUseCase {
  final FacturacionRepository repository;

  ObtenerFacturacionUseCase(this.repository);

  Future<Either<Failure, List<FacturacionTicketEntity>>> call() {
    return repository.obtenerTodos();
  }
}
