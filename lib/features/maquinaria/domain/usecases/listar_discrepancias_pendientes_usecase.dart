// lib/features/maquinaria/domain/usecases/listar_discrepancias_pendientes_usecase.dart

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import '../entities/movimiento_maquinaria.dart';
import '../repositories/maquinaria_repository.dart';

class ListarDiscrepanciasPendientesUseCase {
  final IMaquinariaRepository repository;

  const ListarDiscrepanciasPendientesUseCase(this.repository);

  Future<Either<Failure, List<MovimientoMaquinaria>>> call() => repository.discrepanciasPendientes();
}
