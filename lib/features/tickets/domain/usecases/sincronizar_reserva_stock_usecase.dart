// lib/features/tickets/domain/usecases/sincronizar_reserva_stock_usecase.dart
//
// 🔄 Mantiene la reserva de stock al día después de que un ticket cambia de
// estado (paso a Costos, dictamen de garantía, finalización, cambio forzado
// por el administrador, cierre de Proceso de Trabajo):
//   - si ya no necesita repuestos (validación de facturación, entrega,
//     finalizado o anulado) libera lo apartado sin despachar, en los dos
//     contadores;
//   - si su reserva pasó a ser OFICIAL (ver ReservaAprobadaService), suma su
//     pendiente a `stockReservadoAprobado`.
// Las dos operaciones son idempotentes en el servidor.
import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/ticket_entity.dart';
import '../repositories/ticket_repository.dart';
import '../services/flujo_reportes_automaticos_service.dart';
import '../services/reserva_aprobada_service.dart';
import '../services/reservas_activas_service.dart';

class SincronizarReservaStockUseCase {
  final ITicketRepository repository;

  SincronizarReservaStockUseCase(this.repository);

  /// [ticket]: el ticket YA guardado con su nuevo estado.
  Future<Either<Failure, void>> call(TicketEntity ticket) async {
    if (!FlujoReportesAutomaticosService.usa(ticket)) return const Right(null);
    if (ReservasActivasService.estadosSinNecesidad.contains(ticket.estadoActual)) {
      return repository.liberarReservaPendiente(ticketId: ticket.id);
    }
    if (ReservaAprobadaService.correspondeAplicar(ticket)) {
      return repository.aplicarReservaAprobada(ticketId: ticket.id);
    }
    return const Right(null);
  }
}
