// lib/core/services/subida_multiple_service.dart
//
// Subida de varios archivos: hasta 3 fotos o documentos a la vez y los videos
// de uno en uno. Conserva el orden de las URL, avisa el avance y reintenta
// solo el archivo que falla. O suben todos, o devuelve cuál no se pudo subir:
// nunca una lista incompleta como si estuviera completa.

import 'package:dartz/dartz.dart';

import '../errors/failures.dart';

/// Archivo que no se pudo subir después de los reintentos, y por qué.
class FallaSubida {
  final String nombre;
  final Failure causa;
  const FallaSubida(this.nombre, this.causa);
}

class SubidaMultipleService {
  static const int maximoSimultaneas = 3;

  /// Esperas antes de cada reintento del archivo que falló.
  static const List<Duration> esperasReintento = [Duration(seconds: 1), Duration(seconds: 3)];

  /// Un intento más largo que esto ya fue reintentado por Firebase por dentro:
  /// no se repite, para no dejar a la persona esperando el doble.
  static const Duration intentoLargo = Duration(minutes: 1);

  static const _extensionesVideo = {'mp4', 'm4v', 'mov', 'webm', '3gp', 'avi', 'mkv'};

  static bool esVideo(String nombre, [String? tipoContenido]) =>
      (tipoContenido?.startsWith('video/') ?? false) ||
      _extensionesVideo.contains(nombre.toLowerCase().split('.').last);

  /// "3 de 8": avance que ve la persona ([avisar] recibe subidos y total).
  static Future<Either<FallaSubida, List<String>>> subir<T>(
    List<T> archivos, {
    required String Function(T archivo) nombre,
    required Future<Either<Failure, String>> Function(T archivo) subir,
    String? Function(T archivo)? tipoContenido,
    void Function(int subidos, int total)? avisar,
    List<Duration> esperas = esperasReintento,
  }) async {
    final urls = List<String?>.filled(archivos.length, null);
    FallaSubida? falla;
    var subidos = 0;

    Future<void> subirUno(int i) async {
      final archivo = archivos[i];
      for (var intento = 0;; intento++) {
        final duracion = Stopwatch()..start();
        Either<Failure, String> r;
        try {
          r = await subir(archivo);
        } catch (e) {
          r = Left(ServerFailure('$e'));
        }
        final error = r.fold<Failure?>((f) => f, (_) => null);
        if (error == null) {
          urls[i] = r.getOrElse(() => '');
          subidos++;
          if (falla == null) avisar?.call(subidos, archivos.length);
          return;
        }
        if (falla != null) return; // otro ya falló: no vale la pena insistir
        if (intento >= esperas.length || duracion.elapsed > intentoLargo) {
          falla = FallaSubida(nombre(archivo), error);
          return;
        }
        await Future<void>.delayed(esperas[intento]);
        if (falla != null) return;
      }
    }

    // Toma el siguiente de la cola hasta terminarla o hasta una falla definitiva.
    Future<void> turno(Iterator<int> cola) async {
      while (falla == null && cola.moveNext()) {
        await subirUno(cola.current);
      }
    }

    bool video(int i) => esVideo(nombre(archivos[i]), tipoContenido?.call(archivos[i]));
    final indices = [for (var i = 0; i < archivos.length; i++) i];

    if (archivos.isNotEmpty) avisar?.call(0, archivos.length);
    final livianos = indices.where((i) => !video(i)).toList().iterator;
    await Future.wait([for (var n = 0; n < maximoSimultaneas; n++) turno(livianos)]);
    await turno(indices.where(video).toList().iterator);

    final f = falla;
    return f != null ? Left(f) : Right([for (final u in urls) u!]);
  }
}
