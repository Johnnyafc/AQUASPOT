// test/features/tickets/subida_trabajo_cubit_test.dart
//
// Fotos y videos de Proceso de Trabajo: suben al elegirlos, no se repiten y
// lo que falla se reintenta solo.
import 'dart:async';
import 'dart:typed_data';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/limite_video_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_archivo_adjunto_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/subida_trabajo_cubit.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

/// Storage de mentira: cada subida termina cuando la prueba lo dice.
class _Storage extends Fake implements SubirArchivoAdjuntoUseCase {
  final enCurso = <String, ({Completer<Either<Failure, String>> fin, bool Function(double)? alAvanzar})>{};
  final pedidos = <String>[];

  @override
  Future<Either<Failure, String>> call(ArchivoAdjunto a, String ticketId,
      {String carpeta = 'evidencia', bool Function(double avance)? alAvanzar}) {
    pedidos.add('$carpeta/${a.nombre}');
    final fin = Completer<Either<Failure, String>>();
    enCurso[a.nombre] = (fin: fin, alAvanzar: alAvanzar);
    return fin.future;
  }

  Future<void> termina(String n, {bool bien = true}) async {
    enCurso.remove(n)!.fin.complete(bien ? Right('https://f/$n') : const Left(NetworkFailure('sin red')));
    await pumpEventQueue();
  }
}

ArchivoAdjunto _a(String nombre) => ArchivoAdjunto(bytes: Uint8List.fromList([1]), nombre: nombre);

void main() {
  late _Storage storage;
  late SubidaTrabajoCubit cubit;
  setUp(() {
    storage = _Storage();
    cubit = SubidaTrabajoCubit(ticketId: 'T', subirArchivo: storage, esperas: const []);
  });
  tearDown(() => cubit.close());

  test('sube al agregar: 3 fotos a la vez y los videos de uno en uno al final', () async {
    final v1 = _a('v1');
    cubit.agregar(v1, esVideo: true); // único por ahora: empieza ya
    cubit.agregar(_a('v2'), esVideo: true);
    for (final n in ['f1', 'f2', 'f3', 'f4']) {
      cubit.agregar(_a(n), esVideo: false);
    }
    expect(storage.enCurso.keys, ['v1', 'f1', 'f2', 'f3']);
    await storage.termina('v1');
    expect(storage.enCurso.keys, ['f1', 'f2', 'f3', 'f4'].take(3), reason: 'v2 espera a las fotos');
    for (final n in ['f1', 'f2', 'f3', 'f4']) {
      await storage.termina(n);
    }
    expect(storage.enCurso.keys, ['v2']);
    expect(storage.pedidos.first, 'evidencia_trabajo/videos/v1');
    expect(cubit.urlDe(v1.bytes), 'https://f/v1');
  });

  test('esperarTodo: null si todo subió; si algo falla, reintenta solo eso', () async {
    final buena = _a('buena'), mala = _a('mala');
    cubit.agregar(buena, esVideo: false);
    cubit.agregar(mala, esVideo: false);
    final primera = cubit.esperarTodo();
    await storage.termina('buena');
    await storage.termina('mala', bien: false);
    expect(await primera, 'mala');
    expect(cubit.de(mala.bytes)!.fallo, isTrue);

    final segunda = cubit.esperarTodo();
    expect(storage.enCurso.keys, ['mala']);
    await storage.termina('mala');
    expect(await segunda, isNull);
    expect(storage.pedidos.where((p) => p.endsWith('buena')), hasLength(1));
  });

  test('lo recuperado del borrador ya subido no se vuelve a subir', () async {
    final a = _a('f');
    cubit.agregar(a, esVideo: false, url: 'https://f/ya');
    expect(storage.pedidos, isEmpty);
    expect(await cubit.esperarTodo(), isNull);
    expect(cubit.urlDe(a.bytes), 'https://f/ya');
  });

  test('quitar un video a medias lo cancela y deja subir al siguiente', () async {
    final equivocado = _a('v1');
    cubit.agregar(equivocado, esVideo: true);
    cubit.agregar(_a('v2'), esVideo: true);
    final avanzar = storage.enCurso['v1']!.alAvanzar!;
    expect(avanzar(0.45), isTrue);
    expect(cubit.state.resumen, 'Subiendo 0 de 2 · video 45 %');
    cubit.quitar(equivocado.bytes);
    expect(avanzar(0.5), isFalse);
    expect(storage.enCurso.keys, contains('v2'));
    await storage.termina('v1');
    expect(cubit.de(equivocado.bytes), isNull);
  });

  test('dos archivos con el mismo contenido y nombre son dos archivos', () {
    cubit.agregar(_a('x'), esVideo: false);
    cubit.agregar(_a('x'), esVideo: false);
    expect(cubit.state.archivos, hasLength(2));
  });

  test('salir de la pantalla cancela lo que faltaba y no deja a nadie esperando', () async {
    cubit.agregar(_a('f'), esVideo: false);
    final espera = cubit.esperarTodo();
    final avanzar = storage.enCurso['f']!.alAvanzar!;
    await cubit.close();
    await espera;
    expect(avanzar(0.9), isFalse);
  });

  test('aviso de video: solo si pasa de 60 segundos o de 50 MB', () {
    const mb = 1024 * 1024;
    expect(LimiteVideoService.aviso(bytes: 50 * mb, duracion: const Duration(seconds: 60)), isNull);
    expect(LimiteVideoService.aviso(bytes: 80 * mb), contains('80 MB'));
    expect(LimiteVideoService.aviso(bytes: mb, duracion: const Duration(seconds: 95)), contains('95 segundos'));
  });
}
