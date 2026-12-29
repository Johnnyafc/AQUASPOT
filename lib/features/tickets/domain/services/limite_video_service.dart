// lib/features/tickets/domain/services/limite_video_service.dart
//
// 🎥 Videos de Proceso de Trabajo: cuándo avisar que uno es muy largo o muy
// pesado. Es un aviso, no un bloqueo: la persona decide si lo adjunta igual.

class LimiteVideoService {
  LimiteVideoService._();

  static const Duration duracionMaxima = Duration(seconds: 60);
  static const int pesoMaximoMb = 50;

  /// Texto del aviso, o null si el video está dentro de lo recomendado.
  /// [duracion] null = no se pudo leer (o no se exige).
  static String? aviso({required int bytes, Duration? duracion}) {
    final mb = bytes / (1024 * 1024);
    final motivos = [
      if (duracion != null && duracion > duracionMaxima)
        'dura ${duracion.inSeconds} segundos (lo recomendado es hasta ${duracionMaxima.inSeconds})',
      if (mb > pesoMaximoMb) 'pesa ${mb.toStringAsFixed(0)} MB (lo recomendado es hasta $pesoMaximoMb MB)',
    ];
    return motivos.isEmpty
        ? null
        : 'Este video ${motivos.join(' y ')}. Con señal débil puede tardar mucho en subir.';
  }
}
