// lib/features/maquinaria/domain/usecases/obtener_salidas_referencia_usecase.dart

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import '../entities/activos_viaje.dart';
import '../entities/movimiento_maquinaria.dart';
import '../repositories/maquinaria_repository.dart';

class ObtenerSalidasReferenciaUseCase {
  final IMaquinariaRepository repository;

  const ObtenerSalidasReferenciaUseCase(this.repository);

  Future<Either<Failure, List<MovimientoMaquinaria>>> call(ActivosViaje activos) =>
      repository.obtenerSalidasReferencia(activos);
}
