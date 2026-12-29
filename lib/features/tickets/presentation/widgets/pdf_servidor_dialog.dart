// lib/features/tickets/presentation/widgets/pdf_servidor_dialog.dart
//
// PDF que genera el servidor (acta de recepción o informe técnico): avisa que
// se está generando y, cuando llega por tiempo real, deja abrirlo. Si falló o
// tarda, ofrece volver a pedirlo. Se puede cerrar en cualquier momento.

import 'dart:async';

import 'package:dartz/dartz.dart' show Either;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/ticket_entity.dart';
import '../bloc/ticket_bloc.dart';
import '../bloc/ticket_state.dart';

/// Lo que cambia entre un documento y otro.
typedef DocumentoServidor = ({
  String titulo,
  String? idPedido, // momento del pedido, en milisegundos
  String Function(TicketEntity) url,
  String? Function(TicketEntity) estado,
  Future<Either<Failure, TicketEntity>> Function(TicketEntity) volverAPedir,
  String textoListo,
  String textoGenerando,
  String textoFallo,
  String textoTarda,
  String textoNoAbre,
  String botonAbrir,
  String botonVolverAPedir,
});

class PdfServidorDialog extends StatefulWidget {
  final TicketEntity ticket;
  final DocumentoServidor documento;
  const PdfServidorDialog(this.ticket, this.documento, {super.key});

  /// Pasado este tiempo sin el PDF, se ofrece volver a pedirlo.
  static const Duration esperaNormal = Duration(minutes: 2);

  @override
  State<PdfServidorDialog> createState() => _PdfServidorDialogState();
}

class _PdfServidorDialogState extends State<PdfServidorDialog> {
  late DateTime _pedida = DateTime.fromMillisecondsSinceEpoch(
      int.tryParse(widget.documento.idPedido ?? '') ?? DateTime.now().millisecondsSinceEpoch);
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
    final r = await widget.documento.volverAPedir(ticket);
    if (!mounted) return;
    setState(() {
      _pidiendo = false;
      r.fold((f) => _aviso = f.message, (_) => _pedida = DateTime.now());
    });
  }

  Future<void> _abrir(String url) async {
    final abierto = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!abierto && mounted) setState(() => _aviso = widget.documento.textoNoAbre);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<TicketBloc, TicketState>(
        builder: (context, state) {
          final d = widget.documento;
          final ticket = state.historial.where((t) => t.id == widget.ticket.id).firstOrNull ?? widget.ticket;
          final url = d.url(ticket);
          final lista = url.isNotEmpty;
          final fallo = !lista && d.estado(ticket) == 'error';
          final tarda = !lista && DateTime.now().difference(_pedida) > PdfServidorDialog.esperaNormal;
          final texto = lista
              ? d.textoListo
              : fallo
                  ? d.textoFallo
                  : tarda
                      ? d.textoTarda
                      : d.textoGenerando;
          return AlertDialog(
            title: Text(d.titulo),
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
                  label: Text(d.botonAbrir),
                )
              else if (fallo || tarda)
                FilledButton(
                  onPressed: _pidiendo ? null : () => _pedirDeNuevo(ticket),
                  child: Text(d.botonVolverAPedir),
                ),
            ],
          );
        },
      );
}
