// lib/features/maquinaria/domain/usecases/listar_movimientos_activo_usecase.dart

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/repositories/maquinaria_repository.dart';

class ListarMovimientosActivoUseCase {
  final IMaquinariaRepository repository;

  const ListarMovimientosActivoUseCase(this.repository);

  /// Movimientos donde aparece la serie. Serie vacía -> ValidationFailure.
  Future<Either<Failure, List<MovimientoMaquinaria>>> call(String serie) async {
    final limpia = serie.trim();
    if (limpia.isEmpty) {
      return const Left(ValidationFailure('La serie es obligatoria.'));
    }
    return repository.obtenerMovimientosDeActivo(limpia);
  }
}
