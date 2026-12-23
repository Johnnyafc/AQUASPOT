// lib/features/maquinaria/domain/usecases/listar_estados_activos_usecase.dart

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import '../entities/estado_activo.dart';
import '../repositories/maquinaria_repository.dart';

class ListarEstadosActivosUseCase {
  final IMaquinariaRepository repository;

  const ListarEstadosActivosUseCase(this.repository);

  Future<Either<Failure, List<EstadoActivo>>> call() => repository.listarEstadosActivos();
}
