// lib/features/maquinaria/domain/usecases/cambiar_disponibilidad_activo_usecase.dart
//
// El supervisor o el administrador marca un activo como Disponible o No disponible
// (con un motivo opcional). Un activo "No disponible" no se ofrece en la Salida.

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import '../entities/estado_activo.dart';
import '../entities/persona_movimiento.dart';
import '../repositories/maquinaria_repository.dart';
import '../services/permisos_disponibilidad_service.dart';

class CambiarDisponibilidadActivoUseCase {
  final IMaquinariaRepository repository;

  const CambiarDisponibilidadActivoUseCase(this.repository);

  Future<Either<Failure, void>> call({
    required String serie,
    required TipoActivoMaquinaria tipo,
    required bool disponible,
    String? motivo,
    required PersonaMovimiento por,
  }) async {
    if (serie.trim().isEmpty) {
      return const Left(ValidationFailure('La serie es obligatoria.'));
    }
    if (!PermisosDisponibilidadService.puedeCambiar(por.rol)) {
      return const Left(ValidationFailure(
        'Solo el supervisor o el administrador pueden cambiar la disponibilidad.',
      ));
    }
    return repository.cambiarDisponibilidadActivo(
      serie: serie.trim(),
      tipo: tipo,
      disponible: disponible,
      motivo: (motivo ?? '').trim(),
      por: por,
    );
  }
}
