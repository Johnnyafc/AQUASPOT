// lib/features/maquinaria/presentation/util/lector_archivo_util.dart
//
// Convierte el XFile elegido (image_picker) en ArchivoAdjunto y mide la duración de un
// video (blueprint 1c, sección 3).
// - deXFile: lee los bytes y arma el ArchivoAdjunto.
// - duracionVideo: en web se abre por URL (blob); en móvil, por archivo. El controlador
//   se libera siempre; si no se puede medir, devuelve null.

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';

class LectorArchivoUtil {
  /// Tiempo máximo para leer la duración; pasado, se da por no medible.
  static const Duration _esperaMaxima = Duration(seconds: 20);

  /// Lee los bytes del archivo y arma el ArchivoAdjunto (nombre del archivo, tipo opcional).
  static Future<ArchivoAdjunto> deXFile(XFile x, {String? tipoContenido}) async {
    final bytes = await x.readAsBytes();
    return ArchivoAdjunto(bytes: bytes, nombre: x.name, tipoContenido: tipoContenido);
  }

  /// Duración del video elegido; null si no se puede medir.
  static Future<Duration?> duracionVideo(XFile x) async {
    VideoPlayerController? controlador;
    try {
      controlador = kIsWeb
          ? VideoPlayerController.networkUrl(Uri.parse(x.path))
          : VideoPlayerController.file(File(x.path));
      await controlador.initialize().timeout(_esperaMaxima);
      return controlador.value.duration;
    } catch (error) {
      debugPrint('No se pudo medir la duración del video: $error');
      return null;
    } finally {
      await controlador?.dispose();
    }
  }
}
