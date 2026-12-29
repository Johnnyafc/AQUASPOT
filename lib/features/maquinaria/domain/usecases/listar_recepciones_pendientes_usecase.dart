// lib/features/maquinaria/domain/usecases/listar_recepciones_pendientes_usecase.dart

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import '../entities/movimiento_maquinaria.dart';
import '../repositories/maquinaria_repository.dart';

class ListarRecepcionesPendientesUseCase {
  final IMaquinariaRepository repository;

  const ListarRecepcionesPendientesUseCase(this.repository);

  Future<Either<Failure, List<MovimientoMaquinaria>>> call(String uid, {bool todas = false}) =>
      repository.recepcionesPendientes(uid, todas: todas);
}
