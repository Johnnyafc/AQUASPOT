// lib/features/maquinaria/domain/usecases/guardar_estado_activo_usecase.dart

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import '../entities/estado_activo.dart';
import '../repositories/maquinaria_repository.dart';

class GuardarEstadoActivoUseCase {
  final IMaquinariaRepository repository;

  const GuardarEstadoActivoUseCase(this.repository);

  /// Valida el estado antes de guardarlo: serie, camaronera (si está en camaronera)
  /// y horómetro no negativo.
  Future<Either<Failure, void>> call(EstadoActivo estado) async {
    if (estado.serie.trim().isEmpty) {
      return const Left(ValidationFailure('La serie es obligatoria.'));
    }
    final camaronera = estado.camaronera?.trim() ?? '';
    if (estado.ubicacion == UbicacionActivo.camaronera && camaronera.isEmpty) {
      return const Left(ValidationFailure('La camaronera es obligatoria.'));
    }
    final horometro = estado.ultimoHorometro;
    if (horometro != null && horometro < 0) {
      return const Left(ValidationFailure('El horómetro no puede ser negativo.'));
    }
    return repository.guardarEstadoActivo(estado);
  }
}
