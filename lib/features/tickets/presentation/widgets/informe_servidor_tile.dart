// lib/features/tickets/presentation/widgets/informe_servidor_tile.dart
//
// Fila del informe técnico que genera el servidor, para las pantallas que
// muestran los documentos de la evaluación. Se actualiza sola: mientras no
// está dice que se está generando y, cuando llega, lo abre.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../injection_container.dart' as di;
import '../../domain/entities/ticket_entity.dart';
import '../../domain/usecases/solicitar_informe_servidor_usecase.dart';
import '../bloc/ticket_bloc.dart';
import '../bloc/ticket_state.dart';
import 'pdf_servidor_dialog.dart';

class InformeServidorTile extends StatelessWidget {
  final TicketEntity ticket;
  final EdgeInsetsGeometry? contentPadding;
  const InformeServidorTile(this.ticket, {super.key, this.contentPadding});

  static String _url(TicketEntity t) => t.evaluacionTecnica?.urlsAdjuntosPdf.lastOrNull ?? '';

  void _abrir(BuildContext context, TicketEntity t) => showDialog<void>(
        context: context,
        builder: (_) => PdfServidorDialog(t, (
          titulo: 'Informe de ${t.id}',
          idPedido: t.solicitudInforme?.id,
          url: _url,
          estado: (t) => t.estadoInformeServidor,
          volverAPedir: (t) => di.sl<SolicitarInformeServidorUseCase>()(t),
          textoListo: 'El informe ya está listo.',
          textoGenerando: 'El informe se está generando. Puede esperar aquí o cerrar: quedará en este requerimiento.',
          textoFallo: 'El servidor no pudo generar el informe. La evaluación sí quedó guardada.',
          textoTarda: 'El informe está tardando más de lo normal. La evaluación sí quedó guardada.',
          textoNoAbre: 'No se pudo abrir el informe.',
          botonAbrir: 'Abrir informe',
          botonVolverAPedir: 'Volver a pedirlo',
        )),
      );

  @override
  Widget build(BuildContext context) => BlocBuilder<TicketBloc, TicketState>(
        builder: (context, state) {
          final t = state.historial.where((x) => x.id == ticket.id).firstOrNull ?? ticket;
          final listo = _url(t).isNotEmpty;
          final fallo = !listo && t.estadoInformeServidor == 'error';
          return ListTile(
            contentPadding: contentPadding,
            leading: Icon(
              listo ? Icons.picture_as_pdf : (fallo ? Icons.warning_amber_rounded : Icons.hourglass_top_rounded),
              color: listo ? Colors.red : Colors.orange,
            ),
            title: const Text('Informe técnico (PDF)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            subtitle: Text(
              listo
                  ? 'Ya está listo. Toque para abrirlo.'
                  : fallo
                      ? 'No se pudo generar. Toque para volver a pedirlo.'
                      : 'El informe se está generando.',
              style: const TextStyle(fontSize: 12),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _abrir(context, t),
          );
        },
      );
}
