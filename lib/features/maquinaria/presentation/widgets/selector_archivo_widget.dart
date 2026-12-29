// lib/features/maquinaria/presentation/widgets/selector_archivo_widget.dart
//
// Selector de foto o video (blueprint 1c, sección 3).
// - esVideo: false = foto ('Tomar foto' / 'Galería'); true = video ('Grabar' / 'Elegir',
//   máximo 60 s: si la duración medida pasa de 60 s, se rechaza con un aviso).
// - onElegido: entrega el archivo y su duración (null en fotos).
// - archivo / onQuitar: con archivo elegido se ve su nombre y 'Quitar'; sin archivo, los
//   botones de elegir (así se usan las evidencias de un hallazgo).
// - etiqueta y obligatorio: título y marca de obligatorio (foto del horómetro).

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/utils/limites_foto.dart';

import 'package:aquaspot_postventa/core/theme/ticket_visual_theme.dart';

import 'package:aquaspot_postventa/features/maquinaria/presentation/util/lector_archivo_util.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';

/// Recibe el archivo elegido y su duración (null si es foto).
typedef AlElegirArchivo = void Function(ArchivoAdjunto archivo, Duration? duracion);

class SelectorArchivoWidget extends StatelessWidget {
  const SelectorArchivoWidget(
    this.esVideo,
    this.onElegido, {
    super.key,
    this.etiqueta = '',
    this.archivo,
    this.onQuitar,
    this.obligatorio = false,
  });

  static const Duration _maximaDuracionVideo = Duration(seconds: 60);

  final bool esVideo;
  final AlElegirArchivo onElegido;
  final String etiqueta;
  final ArchivoAdjunto? archivo;
  final VoidCallback? onQuitar;
  final bool obligatorio;

  @override
  Widget build(BuildContext context) {
    final elegido = archivo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (etiqueta.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              obligatorio ? '$etiqueta (obligatorio)' : etiqueta,
              style: const TextStyle(
                color: kTicketTextoPrincipal,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        if (elegido != null)
          Container(
            padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
            decoration: BoxDecoration(
              color: kTicketExito.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  esVideo ? Icons.videocam_outlined : Icons.check_circle_outline,
                  size: 20,
                  color: kTicketExito,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(elegido.nombre, overflow: TextOverflow.ellipsis)),
                if (onQuitar != null)
                  TextButton(onPressed: onQuitar, child: const Text('Quitar')),
              ],
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _elegir(context, camara: true),
                icon: Icon(esVideo ? Icons.videocam_outlined : Icons.photo_camera_outlined),
                label: Text(esVideo ? 'Grabar' : 'Tomar foto'),
              ),
              OutlinedButton.icon(
                onPressed: () => _elegir(context, camara: false),
                icon: Icon(esVideo ? Icons.video_library_outlined : Icons.photo_library_outlined),
                label: Text(esVideo ? 'Elegir' : 'Galería'),
              ),
            ],
          ),
      ],
    );
  }

  Future<void> _elegir(BuildContext context, {required bool camara}) async {
    final mensajero = ScaffoldMessenger.of(context);
    final origen = camara ? ImageSource.camera : ImageSource.gallery;
    try {
      final picker = ImagePicker();
      if (esVideo) {
        final video = await picker.pickVideo(source: origen, maxDuration: _maximaDuracionVideo);
        if (video == null) return;
        final duracion = await LectorArchivoUtil.duracionVideo(video);
        if (duracion != null && duracion > _maximaDuracionVideo) {
          mensajero.showSnackBar(
            const SnackBar(content: Text('El video no puede durar más de 60 segundos.')),
          );
          return;
        }
        final adjunto = await LectorArchivoUtil.deXFile(video);
        onElegido(adjunto, duracion);
      } else {
        final foto = await picker.pickImage(source: origen, maxWidth: ladoMaximoFoto, maxHeight: ladoMaximoFoto, imageQuality: 70);
        if (foto == null) return;
        final adjunto = await LectorArchivoUtil.deXFile(foto, tipoContenido: 'image/jpeg');
        onElegido(adjunto, null);
      }
    } catch (_) {
      mensajero.showSnackBar(
        const SnackBar(
          backgroundColor: kTicketError,
          content: Text('No se pudo adjuntar el archivo.'),
        ),
      );
    }
  }
}
