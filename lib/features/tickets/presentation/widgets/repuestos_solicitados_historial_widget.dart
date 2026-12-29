// lib/features/tickets/presentation/widgets/repuestos_solicitados_historial_widget.dart
//
// 📜 HISTORIAL: repuestos que se están solicitando (Venta de Repuesto y OT de
// mantenimiento interno). Solo dibuja lo que entrega
// `HistorialTicketService` — código, descripción y cantidad, NUNCA costos.
//   • RepuestosSolicitadosTarjetaWidget: para la tarjeta (hasta 3 + "y N más").
//   • RepuestosSolicitadosDetalleWidget: tabla completa para el detalle.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../domain/entities/ticket_entity.dart';
import '../../domain/services/historial_ticket_service.dart';
import '../../../../core/theme/ticket_visual_theme.dart';
import 'copy_icon_button_widget.dart';
import 'tabla_desplazable_widget.dart';

/// Tarjeta del Historial: lista corta de repuestos solicitados.
class RepuestosSolicitadosTarjetaWidget extends StatelessWidget {
  final TicketEntity ticket;

  const RepuestosSolicitadosTarjetaWidget({super.key, required this.ticket});

  @override
  Widget build(BuildContext context) {
    final (:visibles, :restantes) = HistorialTicketService.paraTarjeta(ticket);
    if (visibles.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(
            children: [
              Icon(Icons.build_circle_outlined, size: 15, color: kTicketIcono),
              SizedBox(width: 6),
              Text('Repuestos solicitados:',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: kTicketTextoPrincipal)),
            ],
          ),
          for (final r in visibles)
            Padding(
              padding: const EdgeInsets.only(left: 21, top: 2),
              child: Text(
                '• ${r.lineaCorta}${r.aviso != null && r.aviso != r.codigo ? ' (${r.aviso})' : ''}',
                style: const TextStyle(fontSize: 12.5, color: kTicketTextoPrincipal),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          if (restantes > 0)
            Padding(
              padding: const EdgeInsets.only(left: 21, top: 2),
              child: Text('y $restantes más',
                  style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: kTicketTextoSecundario)),
            ),
        ],
      ),
    );
  }
}

/// Detalle del Historial: tabla completa de repuestos solicitados.
class RepuestosSolicitadosDetalleWidget extends StatelessWidget {
  final TicketEntity ticket;

  const RepuestosSolicitadosDetalleWidget({super.key, required this.ticket});

  static const _encabezado = TextStyle(fontWeight: FontWeight.bold, fontSize: 12);
  static const _celda = TextStyle(fontSize: 12);

  @override
  Widget build(BuildContext context) {
    final items = HistorialTicketService.repuestosSolicitados(ticket);
    if (items.isEmpty) return const SizedBox.shrink();
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: const Key('btn_copiar_repuestos_solicitados_tsv'),
                onPressed: () {
                  final buffer = StringBuffer()..writeln('Código\tDescripción\tCantidad');
                  for (final r in items) {
                    buffer.writeln('${r.codigo}\t${r.descripcion}\t${r.cantidad}');
                  }
                  Clipboard.setData(ClipboardData(text: buffer.toString()));
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('📋 Tabla de repuestos solicitados copiada al portapapeles.'),
                    backgroundColor: Color(0xFF003366),
                    duration: Duration(seconds: 2),
                  ));
                },
                icon: const Icon(Icons.copy_all, size: 16),
                label: const Text('Copiar Tabla'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF003366),
                  textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TablaDesplazableWidget(
              anchoMinimo: 560,
              child: Table(
                columnWidths: const {
                  0: FlexColumnWidth(2),
                  1: FlexColumnWidth(3),
                  2: FlexColumnWidth(1.4),
                },
                border: TableBorder(horizontalInside: BorderSide(color: Colors.grey.shade300)),
                children: [
                  const TableRow(children: [
                    Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Text('Código', style: _encabezado)),
                    Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Text('Descripción', style: _encabezado)),
                    Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Text('Cantidad', style: _encabezado)),
                  ]),
                  for (final r in items)
                    TableRow(children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Expanded(child: Text(r.codigo, style: _celda)),
                          CopyIconButtonWidget(etiqueta: 'Código', valor: r.codigo),
                        ]),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            Expanded(child: Text(r.descripcion, style: _celda)),
                            if (r.descripcion.isNotEmpty)
                              CopyIconButtonWidget(etiqueta: 'Descripción', valor: r.descripcion),
                          ]),
                          if (r.aviso != null && r.aviso != r.codigo)
                            Text(r.aviso!,
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.orange.shade800)),
                        ]),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Text(r.cantidad, style: _celda),
                      ),
                    ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
