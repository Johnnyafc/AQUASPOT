// lib/features/maquinaria/domain/usecases/registrar_movimiento_usecase.dart
//
// Registra una salida o retorno de maquinaria: valida los datos, sube los
// archivos (foto del horómetro, evidencias del checklist y video final) y
// guarda el movimiento.

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/core/services/subida_multiple_service.dart';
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

  final List<Duration> esperasSubida;

  const RegistrarMovimientoUseCase(
    this.repository, {
    this.esperasSubida = SubidaMultipleService.esperasReintento,
  });

  Future<Either<Failure, MovimientoMaquinaria>> call(
    DatosMovimiento datos, {
    required CapacidadesPorSerie capacidades,
    double? ultimoHorometro,
    required PersonaMovimiento usuario,
    ReferenciaSalida referencia = ReferenciaSalida.vacia,
    DateTime? ahora,
    void Function(int subidos, int total)? alAvanzar,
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
    final porSubir = <({ArchivoAdjunto archivo, String carpeta})>[];
    final foto = datos.fotoHorometro;
    final llevaFoto = datos.activos.tieneMaquina && foto != null;
    if (llevaFoto) porSubir.add((archivo: foto, carpeta: 'horometro'));

    final tramos = <String, (int, int)>{}; // ítem → sus posiciones en la lista
    final secciones = ChecklistMaquinariaService.seccionesAplicables(datos.activos, capacidades);
    for (final seccion in secciones) {
      for (final item in seccion.items) {
        final archivos = datos.respuestas[item.id]?.evidencias ?? const <ArchivoAdjunto>[];
        if (archivos.isEmpty) continue;
        tramos[item.id] = (porSubir.length, porSubir.length + archivos.length);
        porSubir.addAll([for (final a in archivos) (archivo: a, carpeta: 'componentes/${item.id}')]);
      }
    }
    final video = datos.videoFinal;
    if (video != null) porSubir.add((archivo: video, carpeta: 'video'));

    final subida = await SubidaMultipleService.subir(
      porSubir,
      nombre: (p) => p.archivo.nombre,
      tipoContenido: (p) => p.archivo.tipoContenido,
      subir: (p) => repository.subirArchivo(p.archivo, movimientoId: id, carpeta: p.carpeta),
      avisar: alAvanzar,
      esperas: esperasSubida,
    );
    final falla = subida.fold<Failure?>((f) => f.causa, (_) => null);
    if (falla != null) return Left(falla);
    final urls = subida.getOrElse(() => const []);

    // 4) Movimiento armado con las URLs ya subidas; 5) se registra.
    final movimiento = ConstructorMovimientoService.armar(
      id: id,
      datos: datos,
      capacidades: capacidades,
      usuario: usuario,
      urlFotoHorometro: llevaFoto ? urls.first : null,
      urlsEvidencias: {for (final t in tramos.entries) t.key: urls.sublist(t.value.$1, t.value.$2)},
      urlVideoFinal: video != null ? urls.last : null,
      accesoriosFaltantes: datos.tipo == TipoMovimiento.retorno
          ? ReglaRetornoService.detalleFaltantes(datos.respuestas, referencia)
          : const [],
      ahora: ahora ?? DateTime.now(),
    );
    return repository.registrarMovimiento(movimiento);
  }
}
