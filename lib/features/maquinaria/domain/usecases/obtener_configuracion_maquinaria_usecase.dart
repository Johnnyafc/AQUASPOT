// lib/features/maquinaria/domain/usecases/obtener_configuracion_maquinaria_usecase.dart

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import '../entities/configuracion_maquinaria.dart';
import '../repositories/maquinaria_repository.dart';

class ObtenerConfiguracionMaquinariaUseCase {
  final IMaquinariaRepository repository;

  const ObtenerConfiguracionMaquinariaUseCase(this.repository);

  Future<Either<Failure, ConfiguracionMaquinaria>> call() => repository.obtenerConfiguracion();
}
