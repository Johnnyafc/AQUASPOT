// lib/features/maquinaria/domain/usecases/registrar_movimiento_usecase.dart
//
// Registra una salida o retorno de maquinaria: valida los datos, sube los
// archivos (foto del horómetro, evidencias del checklist y video final) y
// guarda el movimiento.

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';
import '../entities/datos_movimiento.dart';
import '../entities/movimiento_maquinaria.dart';
import '../entities/persona_movimiento.dart';
import '../entities/referencia_salida.dart';
import '../entities/tipo_movimiento.dart';
import '../repositories/maquinaria_repository.dart';
import '../services/capacidades_maquinaria_service.dart';
import '../services/checklist_maquinaria_service.dart';
import '../services/constructor_movimiento_service.dart';
import '../services/regla_retorno_service.dart';
import '../services/validacion_movimiento_service.dart';

class RegistrarMovimientoUseCase {
  final IMaquinariaRepository repository;

  const RegistrarMovimientoUseCase(this.repository);

  Future<Either<Failure, MovimientoMaquinaria>> call(
    DatosMovimiento datos, {
    required CapacidadesPorSerie capacidades,
    double? ultimoHorometro,
    required PersonaMovimiento usuario,
    ReferenciaSalida referencia = ReferenciaSalida.vacia,
    DateTime? ahora,
  }) async {
    // 1) Reglas de negocio: con errores no se sube ni se registra nada.
    final errores = ValidacionMovimientoService.validar(
      datos,
      capacidades: capacidades,
      ultimoHorometro: ultimoHorometro,
    );
    if (errores.isNotEmpty) {
      return Left(ValidationFailure(errores.join('\n')));
    }

    // 2) Id del movimiento (una sola vez): carpeta de sus archivos.
    final id = repository.nuevoIdMovimiento();

    // 3) Archivos en orden: foto del horómetro, evidencias del checklist y video.
    final fotos = <String>[];
    final foto = datos.fotoHorometro;
    if (datos.activos.tieneMaquina && foto != null) {
      final falla = await _subir(foto, movimientoId: id, carpeta: 'horometro', urls: fotos);
      if (falla != null) return Left(falla);
    }

    final evidencias = <String, List<String>>{};
    final secciones = ChecklistMaquinariaService.seccionesAplicables(datos.activos, capacidades);
    for (final seccion in secciones) {
      for (final item in seccion.items) {
        final archivos = datos.respuestas[item.id]?.evidencias ?? const <ArchivoAdjunto>[];
        if (archivos.isEmpty) continue;
        final urls = <String>[];
        for (final archivo in archivos) {
          final falla = await _subir(
            archivo,
            movimientoId: id,
            carpeta: 'componentes/${item.id}',
            urls: urls,
          );
          if (falla != null) return Left(falla);
        }
        evidencias[item.id] = urls;
      }
    }

    final videos = <String>[];
    final video = datos.videoFinal;
    if (video != null) {
      final falla = await _subir(video, movimientoId: id, carpeta: 'video', urls: videos);
      if (falla != null) return Left(falla);
    }

    // 4) Movimiento armado con las URLs ya subidas; 5) se registra.
    final movimiento = ConstructorMovimientoService.armar(
      id: id,
      datos: datos,
      capacidades: capacidades,
      usuario: usuario,
      urlFotoHorometro: fotos.isEmpty ? null : fotos.first,
      urlsEvidencias: evidencias,
      urlVideoFinal: videos.isEmpty ? null : videos.first,
      accesoriosFaltantes: datos.tipo == TipoMovimiento.retorno
          ? ReglaRetornoService.detalleFaltantes(datos.respuestas, referencia)
          : const [],
      ahora: ahora ?? DateTime.now(),
    );
    return repository.registrarMovimiento(movimiento);
  }

  /// Sube un archivo y agrega su URL a [urls]. Devuelve el fallo si no se pudo.
  Future<Failure?> _subir(
    ArchivoAdjunto archivo, {
    required String movimientoId,
    required String carpeta,
    required List<String> urls,
  }) async {
    final resultado = await repository.subirArchivo(
      archivo,
      movimientoId: movimientoId,
      carpeta: carpeta,
    );
    return resultado.fold<Failure?>(
      (fallo) => fallo,
      (url) {
        urls.add(url);
        return null;
      },
    );
  }
}
