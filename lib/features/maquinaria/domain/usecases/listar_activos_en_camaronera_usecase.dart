// lib/features/maquinaria/domain/usecases/listar_activos_en_camaronera_usecase.dart

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import '../entities/estado_activo.dart';
import '../repositories/maquinaria_repository.dart';

class ListarActivosEnCamaroneraUseCase {
  final IMaquinariaRepository repository;

  const ListarActivosEnCamaroneraUseCase(this.repository);

  Future<Either<Failure, List<EstadoActivo>>> call() => repository.obtenerActivosEnCamaronera();
}
