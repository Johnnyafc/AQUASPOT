// lib/features/tickets/presentation/widgets/acta_servidor_dialog.dart
//
// Acta de recepción que genera el servidor: avisa que se está generando y,
// cuando llega por tiempo real, deja abrirla e imprimirla. Se puede cerrar en
// cualquier momento: el acta queda igual en la Biblioteca de Documentos.

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../injection_container.dart' as di;
import '../../domain/entities/ticket_entity.dart';
import '../../domain/usecases/solicitar_acta_servidor_usecase.dart';
import '../bloc/ticket_bloc.dart';
import '../bloc/ticket_state.dart';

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

class ActaServidorDialog extends StatefulWidget {
  final TicketEntity ticket;
  const ActaServidorDialog(this.ticket, {super.key});

  /// Pasado este tiempo sin acta, se ofrece volver a pedirla.
  static const Duration esperaNormal = Duration(minutes: 2);

  @override
  State<ActaServidorDialog> createState() => _ActaServidorDialogState();
}

class _ActaServidorDialogState extends State<ActaServidorDialog> {
  late DateTime _pedida = DateTime.fromMillisecondsSinceEpoch(
      int.tryParse(widget.ticket.solicitudActa?.id ?? '') ?? DateTime.now().millisecondsSinceEpoch);
  late final Timer _reloj;
  bool _pidiendo = false;
  String? _aviso;

  @override
  void initState() {
    super.initState();
    _reloj = Timer.periodic(const Duration(seconds: 5), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _reloj.cancel();
    super.dispose();
  }

  Future<void> _pedirDeNuevo(TicketEntity ticket) async {
    setState(() {
      _pidiendo = true;
      _aviso = null;
    });
    final r = await di.sl<SolicitarActaServidorUseCase>()(ticket);
    if (!mounted) return;
    setState(() {
      _pidiendo = false;
      r.fold((f) => _aviso = f.message, (_) => _pedida = DateTime.now());
    });
  }

  Future<void> _abrir(String url) async {
    final abierto = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!abierto && mounted) setState(() => _aviso = 'No se pudo abrir el acta.');
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<TicketBloc, TicketState>(
        builder: (context, state) {
          final ticket = state.historial.where((t) => t.id == widget.ticket.id).firstOrNull ?? widget.ticket;
          final url = ticket.pdfActaUrl ?? '';
          final lista = url.isNotEmpty;
          final fallo = !lista && ticket.estadoActaServidor == 'error';
          final tarda = !lista && DateTime.now().difference(_pedida) > ActaServidorDialog.esperaNormal;
          final texto = lista
              ? 'El acta ya está lista.'
              : fallo
                  ? 'El servidor no pudo generar el acta. El requerimiento sí quedó guardado.'
                  : tarda
                      ? 'El acta está tardando más de lo normal. El requerimiento sí quedó guardado.'
                      : 'El acta se está generando. Puede esperar aquí o cerrar: quedará en Biblioteca de Documentos.';
          return AlertDialog(
            title: Text('Acta de ${ticket.id}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (lista)
                      const Icon(Icons.check_circle, color: Colors.green)
                    else if (fallo || tarda)
                      const Icon(Icons.warning_amber_rounded, color: Colors.orange)
                    else
                      const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
                    const SizedBox(width: 12),
                    Expanded(child: Text(texto)),
                  ],
                ),
                if (_aviso != null) ...[
                  const SizedBox(height: 8),
                  Text(_aviso!, style: const TextStyle(color: Colors.red)),
                ],
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cerrar')),
              if (lista)
                FilledButton.icon(
                  onPressed: () => _abrir(url),
                  icon: const Icon(Icons.print_outlined),
                  label: const Text('Abrir e imprimir'),
                )
              else if (fallo || tarda)
                FilledButton(
                  onPressed: _pidiendo ? null : () => _pedirDeNuevo(ticket),
                  child: const Text('Volver a pedirla'),
                ),
            ],
          );
        },
      );
}
