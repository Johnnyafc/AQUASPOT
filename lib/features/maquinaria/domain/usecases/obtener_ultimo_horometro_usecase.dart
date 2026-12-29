// lib/features/maquinaria/domain/usecases/obtener_ultimo_horometro_usecase.dart

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import '../repositories/maquinaria_repository.dart';

class ObtenerUltimoHorometroUseCase {
  final IMaquinariaRepository repository;

  const ObtenerUltimoHorometroUseCase(this.repository);

  Future<Either<Failure, double?>> call(String serie) => repository.obtenerUltimoHorometro(serie);
}
