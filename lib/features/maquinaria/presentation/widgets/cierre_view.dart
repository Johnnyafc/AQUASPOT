// lib/features/maquinaria/presentation/widgets/cierre_view.dart
//
// Cierre del checklist (blueprint 1c, sección 3): observaciones (texto), video final
// opcional con SelectorArchivoWidget (máximo 60 s) y botón 'Volver a sistemas'.
// Firma: CierreView(String observaciones, ArchivoAdjunto? video, ...). Los callbacks
// con nombre se eligen aquí.

import 'package:flutter/material.dart';

import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/selector_archivo_widget.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';

class CierreView extends StatelessWidget {
  const CierreView(
    this.observaciones,
    this.video, {
    super.key,
    required this.onObservaciones,
    required this.onVideo,
    required this.onQuitarVideo,
    required this.onVolver,
  });

  final String observaciones;
  final ArchivoAdjunto? video;
  final ValueChanged<String> onObservaciones;
  final AlElegirArchivo onVideo;
  final VoidCallback onQuitarVideo;
  final VoidCallback onVolver;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => ContenidoCentradoMaquinaria(
        child: ListView(
          padding: rellenoPaginaMaquinaria(constraints.maxWidth),
          children: [
            const EncabezadoMaquinaria(
              icono: Icons.videocam_outlined,
              titulo: 'Observaciones y video',
              subtitulo: 'Ambos son opcionales.',
            ),
            PanelMaquinaria(
              child: TextFormField(
                initialValue: observaciones,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'Observaciones',
                  alignLabelWithHint: true,
                ),
                onChanged: onObservaciones,
              ),
            ),
            PanelMaquinaria(
              child: SelectorArchivoWidget(
                true,
                onVideo,
                etiqueta: 'Video final (máximo 60 s)',
                archivo: video,
                onQuitar: onQuitarVideo,
              ),
            ),
            const SizedBox(height: 4),
            OutlinedButton.icon(
              onPressed: onVolver,
              icon: const Icon(Icons.arrow_back),
              label: const Text('Volver a sistemas'),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
