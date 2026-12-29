import 'package:flutter/material.dart';

import '../../../../core/widgets/buscador_bandeja.dart';
import '../../domain/entities/ticket_entity.dart';
import '../../domain/services/busqueda_tickets_service.dart';

/// Buscador de las bandejas que muestran requerimientos.
class BuscadorTickets extends StatelessWidget {
  const BuscadorTickets({super.key, required this.tickets, required this.builder, this.avisarSinResultados = true});

  final List<TicketEntity> tickets;
  final Widget Function(BuildContext context, List<TicketEntity> visibles) builder;
  final bool avisarSinResultados;

  @override
  Widget build(BuildContext context) => BuscadorBandeja<TicketEntity>(
        items: tickets,
        textoDe: BusquedaTicketsService.texto,
        ayuda: BusquedaTicketsService.ayuda(tickets),
        avisarSinResultados: avisarSinResultados,
        builder: builder,
      );
}
