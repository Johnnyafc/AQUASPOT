// lib/features/tickets/domain/entities/reserva_ticket_entity.dart
import 'package:equatable/equatable.dart';

/// Lo que UN ticket activo tiene apartado (pendiente por despachar) de UN
/// código, con la fecha en que lo apartó (su Evaluación Técnica). Sirve para
/// repartir el stock por orden de llegada.
///
/// [aprobada]: la reserva ya es OFICIAL (el requerimiento pasó de Cotizado a
/// Costos, o es una OT evaluada); [fechaAprobada] es su orden de llegada en
/// el reparto oficial. Una reserva no aprobada solo sirve de guía de compra.
class ReservaTicket extends Equatable {
  final String ticketId;
  final String codigo; // en mayúsculas, sin espacios a los lados
  final double cantidad;
  final DateTime? fecha;
  final bool aprobada;
  final DateTime? fechaAprobada;

  const ReservaTicket({
    required this.ticketId,
    required this.codigo,
    required this.cantidad,
    this.fecha,
    this.aprobada = false,
    this.fechaAprobada,
  });

  @override
  List<Object?> get props => [ticketId, codigo, cantidad, fecha, aprobada, fechaAprobada];
}
