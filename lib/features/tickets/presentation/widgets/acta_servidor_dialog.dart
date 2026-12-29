// lib/features/tickets/presentation/widgets/acta_servidor_dialog.dart
//
// Acta de recepción que genera el servidor: avisa que se está generando y,
// cuando llega por tiempo real, deja abrirla e imprimirla. Se puede cerrar en
// cualquier momento: el acta queda igual en la Biblioteca de Documentos.

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../../../injection_container.dart' as di;
import '../../domain/entities/ticket_entity.dart';
import '../../domain/usecases/solicitar_acta_servidor_usecase.dart';
import 'pdf_servidor_dialog.dart';

/// Cierra el formulario y vuelve al menú. El acta se imprime encima, sin
/// esperar la ventana de impresión: si el navegador no puede mostrar el PDF,
/// esa espera nunca termina y la persona quedaba atrapada en el formulario.
void salirConActa(BuildContext context, TicketEntity? ticket, {Uint8List? pdf, required String nombre}) {
  final navegador = Navigator.of(context);
  if (pdf != null && pdf.isNotEmpty) {
    unawaited(Printing.layoutPdf(onLayout: (_) async => pdf, name: nombre).then<void>(
      (_) {},
      onError: (Object e) => debugPrint('No se pudo abrir la impresión del acta: $e'),
    ));
  }
  navegador.pushNamedAndRemoveUntil('/', (route) => false);
  if (ticket != null && ticket.actaEnProceso) {
    navegador.push(DialogRoute<void>(context: navegador.context, builder: (_) => ActaServidorDialog(ticket)));
  }
}

class ActaServidorDialog extends StatelessWidget {
  final TicketEntity ticket;
  const ActaServidorDialog(this.ticket, {super.key});

  @override
  Widget build(BuildContext context) => PdfServidorDialog(ticket, (
        titulo: 'Acta de ${ticket.id}',
        idPedido: ticket.solicitudActa?.id,
        url: (t) => t.pdfActaUrl ?? '',
        estado: (t) => t.estadoActaServidor,
        volverAPedir: (t) => di.sl<SolicitarActaServidorUseCase>()(t),
        textoListo: 'El acta ya está lista.',
        textoGenerando: 'El acta se está generando. Puede esperar aquí o cerrar: quedará en Biblioteca de Documentos.',
        textoFallo: 'El servidor no pudo generar el acta. El requerimiento sí quedó guardado.',
        textoTarda: 'El acta está tardando más de lo normal. El requerimiento sí quedó guardado.',
        textoNoAbre: 'No se pudo abrir el acta.',
        botonAbrir: 'Abrir e imprimir',
        botonVolverAPedir: 'Volver a pedirla',
      ));
}
