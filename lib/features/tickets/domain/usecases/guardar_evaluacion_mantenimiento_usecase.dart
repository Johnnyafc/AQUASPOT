// lib/features/tickets/domain/usecases/guardar_evaluacion_mantenimiento_usecase.dart
//
// Guarda la EVALUACIÓN TÉCNICA de un mantenimiento interno (actividades con
// sus fotos ya subidas, informe PDF —subido o pedido al servidor— y Solicitud) y
// lo envía a su destino (EvaluacionMantenimientoService.conDestino: Proceso
// de Trabajo, Despacho Bodega o Compras, según el stock ACTUAL; los
// repuestos sin código, con su ficha, esperan en Costos). Valida antes de
// escribir; aparta el stock en la misma transacción que decide el destino.

import 'package:dartz/dartz.dart';
import '../../../../core/enum/rol_usuario.dart';
import '../../../../core/errors/failures.dart';
import '../entities/actividad_mantenimiento.dart';
import '../entities/ficha_creacion_repuesto_entity.dart';
import '../entities/solicitud_informe_entity.dart';
import '../entities/ticket_entity.dart';
import '../repositories/ticket_repository.dart';
import '../services/evaluacion_mantenimiento_service.dart';

class GuardarEvaluacionMantenimientoUseCase {
  final ITicketRepository repository;

  GuardarEvaluacionMantenimientoUseCase(this.repository);

  Future<Either<Failure, TicketEntity>> call(
    TicketEntity ticket,
    List<ActividadMantenimiento> actividades, {
    Map<String, FichaCreacionRepuestoEntity> fichas = const {},
    required bool necesitaCompras,
    String? motivoNoCompras,
    required String usuarioNombre,
    required RolUsuario rol,
    DateTime? ahora,
    String? urlInformePdf,
    SolicitudInformeEntity? solicitudInforme,
    String? urlSolicitudExcel,
  }) async {
    final errores = EvaluacionMantenimientoService.validar(actividades, fichas: fichas);
    if (errores.isNotEmpty) return Left(ValidationFailure(errores.join('\n')));

    final evaluado = EvaluacionMantenimientoService.construirTicketEvaluado(
      ticket,
      actividades,
      fichas: fichas,
      necesitaCompras: necesitaCompras,
      motivoNoCompras: motivoNoCompras,
      usuarioNombre: usuarioNombre,
      rol: rol,
      ahora: ahora ?? DateTime.now(),
      urlInformePdf: urlInformePdf,
      solicitudInforme: solicitudInforme,
      urlSolicitudExcel: urlSolicitudExcel,
    );

    if (!EvaluacionMantenimientoService.reservaStock(evaluado)) {
      return repository.actualizarTicket(evaluado);
    }
    // Solo se aparta lo que tiene código (los sin código aún no existen en bodega).
    final guardado = await repository.guardarEvaluacionConReservaYDestino(
      ticket: evaluado,
      itemsAReservar: [
        for (final r in evaluado.evaluacionTecnica!.repuestosTaller)
          if (!EvaluacionMantenimientoService.esSinCodigo(r)) {'codigo': r.codigo, 'cantidad': r.cantidad},
      ],
      ajustarConStock: (stock) => EvaluacionMantenimientoService.conDestino(evaluado, stock),
    );
    if (guardado.isLeft()) return guardado;
    // OT: interna, su reserva es OFICIAL desde la evaluación (ver
    // ReservaAprobadaService). Si falla, la evaluación igual quedó guardada;
    // la skill auditar-reservas lo detecta y corrige.
    await repository.aplicarReservaAprobada(ticketId: evaluado.id);
    return guardado;
  }
}
