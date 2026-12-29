// lib/features/maquinaria/domain/usecases/resolver_discrepancia_usecase.dart
//
// El supervisor o el administrador decide la discrepancia, OT por OT o todas juntas:
// - Validar: la OT sigue su curso.
// - Rechazar: la OT se anula y queda lo que registró el técnico.
// La recepción queda habilitada cuando ya no hay ninguna OT pendiente.
// Cada OT primero se cierra en el movimiento (transacción: solo una decisión gana) y, solo si
// quedó rechazada, se anula; así dos decisiones a la vez no dejan la OT anulada con el
// movimiento diciendo "validada". Una discrepancia sin OT (solo accesorios) se decide completa.

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';

import '../entities/discrepancia_movimiento.dart';
import '../entities/movimiento_maquinaria.dart';
import '../repositories/maquinaria_repository.dart';
import '../services/discrepancia_service.dart';
import 'anular_ot_discrepancia_usecase.dart';

class ResolverDiscrepanciaUseCase {
  final IMaquinariaRepository maquinaria;
  final AnularOtDiscrepanciaUseCase anularOt;

  /// Texto del fallo cuando la OT ya la había decidido otra persona.
  static const String mensajeOtYaDecidida = 'ya fue decidida';

  const ResolverDiscrepanciaUseCase({required this.maquinaria, required this.anularOt});

  /// [ticketId]: la OT que se decide; null = todas las que sigan pendientes.
  Future<Either<Failure, void>> call(
    MovimientoMaquinaria m, {
    required bool validar,
    String? ticketId,
    String nota = '',
    required String usuarioNombre,
    required String rol,
    DateTime? ahora,
  }) async {
    if (!DiscrepanciaService.puedeResolver(rol)) {
      return const Left(ValidationFailure(
        'Solo el supervisor o el administrador pueden resolver la discrepancia.',
      ));
    }
    final d = m.discrepancia;
    if (d == null || !d.estaPendiente) {
      return const Left(ValidationFailure('No hay una discrepancia pendiente en este movimiento.'));
    }
    final estado = validar ? EstadoDiscrepancia.validada : EstadoDiscrepancia.rechazada;

    // Sin OT (solo accesorios): se decide la discrepancia completa.
    if (d.ots.isEmpty) {
      return maquinaria.resolverDiscrepancia(
        movimientoId: m.id,
        ticketId: null,
        estado: estado,
        porNombre: usuarioNombre,
        nota: nota.trim(),
      );
    }

    final objetivo = [
      for (final o in d.otsPendientes)
        if (ticketId == null || o.ticketId == ticketId) o,
    ];
    if (objetivo.isEmpty) {
      return const Left(ValidationFailure('Esa OT ya fue decidida.'));
    }
    final sinAnular = <String>[];
    for (final ot in objetivo) {
      final resuelta = await maquinaria.resolverDiscrepancia(
        movimientoId: m.id,
        ticketId: ot.ticketId,
        estado: estado,
        porNombre: usuarioNombre,
        nota: nota.trim(),
      );
      final fallo = resuelta.fold<Failure?>((f) => f, (_) => null);
      if (fallo != null) {
        // Otro supervisor ya la decidió mientras esta pantalla seguía abierta: se sigue con
        // las demás en vez de cortar a la mitad.
        if (fallo.message.contains(mensajeOtYaDecidida)) continue;
        return resuelta;
      }
      if (validar) continue;
      // La anulación es idempotente: se reintenta una vez antes de darla por fallida.
      Failure? falloAnular;
      for (var intento = 0; intento < 2; intento++) {
        final anulada = await anularOt(
          ot.ticketId,
          motivo: 'DISCREPANCIA DE RECEPCIÓN RECHAZADA POR EL SUPERVISOR',
          usuarioNombre: usuarioNombre,
          rol: rol,
          ahora: ahora,
        );
        falloAnular = anulada.fold<Failure?>((f) => f, (_) => null);
        if (falloAnular == null) break;
      }
      if (falloAnular != null) sinAnular.add(ot.ticketId);
    }
    if (sinAnular.isNotEmpty) {
      return Left(ValidationFailure(
        'Quedó rechazada, pero no se pudo anular la OT ${sinAnular.join(', ')}. Anúlala a mano.',
      ));
    }
    return const Right(null);
  }
}
