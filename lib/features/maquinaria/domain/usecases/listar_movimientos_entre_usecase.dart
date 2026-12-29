// lib/features/maquinaria/domain/usecases/listar_movimientos_entre_usecase.dart

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/repositories/maquinaria_repository.dart';

class ListarMovimientosEntreUseCase {
  final IMaquinariaRepository repository;

  const ListarMovimientosEntreUseCase(this.repository);

  /// Movimientos entre dos fechas. Valida que desde no sea mayor que hasta y
  /// que el rango no pase de un año.
  Future<Either<Failure, List<MovimientoMaquinaria>>> call(DateTime desde, DateTime hasta) async {
    // Solo el día, en UTC: el horario de verano no altera la cuenta de días.
    final inicio = DateTime.utc(desde.year, desde.month, desde.day);
    final fin = DateTime.utc(hasta.year, hasta.month, hasta.day);
    if (inicio.isAfter(fin)) {
      return const Left(
        ValidationFailure('La fecha inicial no puede ser mayor que la final.'),
      );
    }
    if (fin.difference(inicio).inDays > 366) {
      return const Left(ValidationFailure('El rango máximo es de un año.'));
    }
    return repository.obtenerMovimientosEntre(desde, hasta);
  }
}
