// lib/features/maquinaria/domain/usecases/accesorios_faltantes_usecases.dart
//
// Bandeja de Logística: retornos donde volvieron menos accesorios de los que salieron.
// Listar trae pendientes y revisados; Marcar da por revisado un retorno.

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import '../entities/movimiento_maquinaria.dart';
import '../entities/persona_movimiento.dart';
import '../repositories/maquinaria_repository.dart';

class ListarAccesoriosFaltantesUseCase {
  final IMaquinariaRepository repository;

  const ListarAccesoriosFaltantesUseCase(this.repository);

  Future<Either<Failure, List<MovimientoMaquinaria>>> call() => repository.accesoriosFaltantes();
}

class MarcarAccesoriosRevisadosUseCase {
  final IMaquinariaRepository repository;

  const MarcarAccesoriosRevisadosUseCase(this.repository);

  Future<Either<Failure, void>> call(MovimientoMaquinaria m, {required PersonaMovimiento por}) {
    if (m.accesoriosFaltantes.isEmpty) {
      return Future.value(const Left(ValidationFailure('Este retorno no tiene accesorios faltantes.')));
    }
    if (m.revisionAccesorios != null) {
      return Future.value(const Left(ValidationFailure('Ya fue marcado como revisado.')));
    }
    return repository.marcarAccesoriosRevisados(movimientoId: m.id, por: por);
  }
}
