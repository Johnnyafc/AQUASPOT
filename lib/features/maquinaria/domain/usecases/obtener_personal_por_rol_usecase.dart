// lib/features/maquinaria/domain/usecases/obtener_personal_por_rol_usecase.dart

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import '../entities/persona_movimiento.dart';
import '../repositories/maquinaria_repository.dart';

class ObtenerPersonalPorRolUseCase {
  final IMaquinariaRepository repository;

  const ObtenerPersonalPorRolUseCase(this.repository);

  Future<Either<Failure, List<PersonaMovimiento>>> call(String rol) =>
      repository.obtenerPersonalPorRol(rol);
}
