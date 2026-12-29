// lib/features/tickets/presentation/widgets/vista_previa_informe_widget.dart
//
// Revisión del informe antes de enviarlo cuando el PDF lo genera el servidor:
// muestra en pantalla lo que dirá y solo arma el PDF en este equipo si la
// persona toca "Ver informe".

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../domain/entities/solicitud_informe_entity.dart';

const _azul = Color(0xFF005A9C);

class VistaPreviaInformeWidget extends StatefulWidget {
  final SolicitudInformeEntity informe;
  final Future<Uint8List> Function() generarPdf;
  final String nombreArchivo;

  const VistaPreviaInformeWidget({
    super.key,
    required this.informe,
    required this.generarPdf,
    required this.nombreArchivo,
  });

  @override
  State<VistaPreviaInformeWidget> createState() => _VistaPreviaInformeWidgetState();
}

class _VistaPreviaInformeWidgetState extends State<VistaPreviaInformeWidget> {
  bool _generando = false;

  Future<void> _verInforme() async {
    setState(() => _generando = true);
    try {
      final pdf = await widget.generarPdf();
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(widget.informe.titulo), backgroundColor: _azul, foregroundColor: Colors.white),
          body: PdfPreview(
            build: (_) => pdf,
            canChangePageFormat: false,
            canChangeOrientation: false,
            canDebug: false,
            pdfFileName: widget.nombreArchivo,
          ),
        ),
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo armar el informe en este equipo: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _generando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.informe;
    const negrita = TextStyle(fontWeight: FontWeight.bold);
    const seccion = TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _azul);
    Widget fotos(List<String> f) => f.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Row(children: [
              const Icon(Icons.photo_library_outlined, size: 16, color: Colors.black54),
              const SizedBox(width: 4),
              Text('${f.length} ${f.length == 1 ? 'foto' : 'fotos'}', style: const TextStyle(fontSize: 12)),
            ]),
          );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(i.titulo, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: _azul)),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: _generando ? null : _verInforme,
            icon: _generando
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.picture_as_pdf),
            label: Text(_generando ? 'Armando informe...' : 'Ver informe'),
          ),
        ),
        const SizedBox(height: 4),
        const Text('Al confirmar, el PDF se genera en el servidor.', style: TextStyle(fontSize: 12, color: Colors.black54)),
        const Divider(height: 24),
        for (final d in i.datos)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 130, child: Text(d.etiqueta, style: const TextStyle(color: Colors.black54))),
              Expanded(child: Text(d.valor, style: negrita)),
            ]),
          ),
        if (i.hallazgos.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text('HALLAZGOS', style: seccion),
          for (final (n, h) in i.hallazgos.indexed) ...[
            const SizedBox(height: 8),
            Text('${n + 1}. ${h.texto}'),
            fotos(h.fotosUrls),
          ],
        ],
        const SizedBox(height: 16),
        Text(i.tituloActividades, style: seccion),
        for (final (n, a) in i.actividades.indexed) ...[
          const SizedBox(height: 8),
          Text('${n + 1}. ${a.nombre}', style: negrita),
          if (a.incluye.isNotEmpty) Text(a.incluye, style: const TextStyle(fontSize: 13)),
          if (a.observacion.isNotEmpty) Text('Observación: ${a.observacion}', style: const TextStyle(fontSize: 13)),
          fotos(a.fotosUrls),
        ],
        if (i.nota != null) ...[
          const SizedBox(height: 16),
          Text(i.nota!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
        ],
        const SizedBox(height: 16),
        const Text('Cordialmente,'),
        Text(i.firma, style: negrita),
      ],
    );
  }
}
