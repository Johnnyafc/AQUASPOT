// lib/features/reportes/domain/entities/facturacion_ticket_entity.dart
import 'package:equatable/equatable.dart';
import 'reporte_semanal_entity.dart';

class FacturacionTicketEntity extends Equatable {
  final String ticketId;
  final bool proformaExiste;
  final List<String> ovNumeros;
  final DateTime? ovFecha;
  final double? ovSubtotal;
  final String? facturaNumero;
  final DateTime? facturaFecha;
  final double? facturaSubtotal;
  final EstadoFacturacion estado;

  const FacturacionTicketEntity({
    required this.ticketId,
    this.proformaExiste = false,
    this.ovNumeros = const [],
    this.ovFecha,
    this.ovSubtotal,
    this.facturaNumero,
    this.facturaFecha,
    this.facturaSubtotal,
    this.estado = EstadoFacturacion.sinProforma,
  });

  @override
  List<Object?> get props => [
        ticketId,
        proformaExiste,
        ovNumeros,
        ovFecha,
        ovSubtotal,
        facturaNumero,
        facturaFecha,
        facturaSubtotal,
        estado,
      ];
}
