// lib/features/maquinaria/domain/usecases/confirmar_recepcion_usecase.dart
//
// Confirma la recepción de un movimiento. Quien confirma debe tener nombre.

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import '../entities/persona_movimiento.dart';
import '../repositories/maquinaria_repository.dart';

class ConfirmarRecepcionUseCase {
  final IMaquinariaRepository repository;

  const ConfirmarRecepcionUseCase(this.repository);

  Future<Either<Failure, void>> call({
    required String movimientoId,
    required PersonaMovimiento por,
    PersonaMovimiento? enNombreDe,
  }) async {
    if (por.nombre.trim().isEmpty) {
      return const Left(ValidationFailure('Falta el nombre de quien confirma.'));
    }
    return repository.confirmarRecepcion(movimientoId: movimientoId, por: por, enNombreDe: enNombreDe);
  }
}
