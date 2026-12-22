// lib/features/maquinaria/domain/usecases/preparar_requerimientos_usecase.dart
//
// Prepara la propuesta de requerimientos (OT) de un movimiento: por cada activo
// con hallazgos busca su OT abierta (por serie) y separa los componentes nuevos
// de los ya reportados. No escribe nada.

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/ticket_repository.dart';

import '../entities/movimiento_maquinaria.dart';
import '../entities/propuesta_requerimiento.dart';
import '../services/hallazgos_service.dart';

class PrepararRequerimientosUseCase {
  final ITicketRepository tickets;

  PrepararRequerimientosUseCase(this.tickets);

  Future<Either<Failure, List<PropuestaRequerimiento>>> call(MovimientoMaquinaria m) async {
    final propuestas = <PropuestaRequerimiento>[];
    for (final grupo in HallazgosService.agruparPorActivo(m)) {
      final consulta = await tickets.buscarOtAbiertaPorSerie(grupo.serie);
      final fallo = consulta.fold<Failure?>((f) => f, (_) => null);
      if (fallo != null) return Left(fallo);
      final existente = consulta.getOrElse(() => null);
      final separados = HallazgosService.filtrarNuevos(
        grupo,
        existente?.mantenimientoInterno?.origenInspeccion,
      );
      propuestas.add(PropuestaRequerimiento(
        grupo: grupo.copyWith(hallazgos: separados.nuevos),
        duplicados: separados.duplicados,
        otExistente: existente,
      ));
    }
    return Right(propuestas);
  }
}
