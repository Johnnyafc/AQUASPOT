// test/features/maquinaria/generar_requerimiento_cubit_test.dart
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/rol_usuario.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/hallazgo_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/item_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/propuesta_requerimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_inspeccion_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/generar_requerimiento_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/preparar_requerimientos_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/generar_requerimiento_cubit.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_state.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';

void main() {
  group('cargar', () {
    test('cargar: prepara las propuestas con valores por defecto', () async {
      // Arrange
      final preparar = _FakePreparar()..respuesta = Right([_propuesta(nuevos: [_fugas, _mangueras])]);
      final cubit = _cubit(
        preparar: preparar,
        generar: _FakeGenerar(),
        movimiento: _movConHallazgos([_fugas, _mangueras]),
      );
      addTearDown(cubit.close);

      // Act
      await cubit.cargar();

      // Assert
      expect(cubit.state.carga, Carga.lista);
      expect(cubit.state.seleccion['AQ2'], unorderedEquals(['hid_fugas_aceite', 'hid_mangueras']));
      expect(
        cubit.state.detalles['AQ2'],
        'Salida MOV-00012 en EXPALSA: Fugas de aceite (Sistema hidráulico) — Mal estado operativo; '
        'Mangueras (Sistema hidráulico) — Mal estado operativo.',
      );
    });

    test('cargar: falla', () async {
      // Arrange
      final preparar = _FakePreparar()..respuesta = const Left(ServerFailure('Sin conexión con Firestore'));
      final cubit = _cubit(
        preparar: preparar,
        generar: _FakeGenerar(),
        movimiento: _movConHallazgos([_fugas]),
      );
      addTearDown(cubit.close);

      // Act
      await cubit.cargar();

      // Assert
      expect(cubit.state.carga, Carga.error);
      expect(cubit.state.mensajeError, 'Sin conexión con Firestore');
    });

    test('cargar: marca lo ya generado', () async {
      // Arrange
      final preparar = _FakePreparar()..respuesta = Right([_propuesta(nuevos: [_fugas, _mangueras])]);
      final cubit = _cubit(
        preparar: preparar,
        generar: _FakeGenerar(),
        movimiento: _movConHallazgos(
          [_fugas, _mangueras],
          requerimientos: [_generado('OT-00007')],
        ),
      );
      addTearDown(cubit.close);

      // Act
      await cubit.cargar();

      // Assert
      expect(cubit.state.generados.containsKey('AQ2'), isTrue);
    });
  });

  group('alternarComponente', () {
    test('alternarComponente: quita y vuelve a poner', () async {
      // Arrange
      final cubit = await _cubitCargado();

      // Act
      cubit.alternarComponente('AQ2', 'hid_fugas_aceite');

      // Assert
      expect(_elegidos(cubit, 'AQ2'), isNot(contains('hid_fugas_aceite')));

      // Act
      cubit.alternarComponente('AQ2', 'hid_fugas_aceite');

      // Assert
      expect(_elegidos(cubit, 'AQ2'), contains('hid_fugas_aceite'));
    });
  });

  group('cambiarDetalle', () {
    test('cambiarDetalle: guarda el texto', () async {
      // Arrange
      final cubit = await _cubitCargado();

      // Act
      cubit.cambiarDetalle('AQ2', 'Texto nuevo para la OT de la bomba');

      // Assert
      expect(cubit.state.detalles['AQ2'], 'Texto nuevo para la OT de la bomba');
    });
  });

  group('puedeGenerar', () {
    test('puedeGenerar: falta descripción', () async {
      // Arrange
      final cubit = await _cubitCargado();
      cubit.cambiarDetalle('AQ2', 'corto');

      // Act
      final puede = cubit.state.puedeGenerar('AQ2');

      // Assert
      expect(puede, isFalse);
    });

    test('puedeGenerar: sin componentes', () async {
      // Arrange
      final cubit = await _cubitCargado();
      cubit.alternarComponente('AQ2', 'hid_fugas_aceite');
      cubit.alternarComponente('AQ2', 'hid_mangueras');

      // Act
      final puede = cubit.state.puedeGenerar('AQ2');

      // Assert
      expect(puede, isFalse);
    });

    test('puedeGenerar: todo listo', () async {
      // Arrange
      final cubit = await _cubitCargado();
      cubit.cambiarDetalle('AQ2', 'Revisar la bomba hidráulica');

      // Act
      final puede = cubit.state.puedeGenerar('AQ2');

      // Assert
      expect(puede, isTrue);
    });
  });

  group('agregarExtra y quitarExtra', () {
    test('agregarExtra y quitarExtra: suman y quitan por índice', () async {
      // Arrange
      final cubit = await _cubitCargado();

      // Act
      cubit.agregarExtra('AQ2', _archivo('a.jpg', 'image/jpeg'));
      cubit.agregarExtra('AQ2', _archivo('b.mp4', 'video/mp4'));
      cubit.quitarExtra('AQ2', 0);

      // Assert
      expect(cubit.state.extras['AQ2']?.map((a) => a.nombre).toList(), ['b.mp4']);
    });
  });

  group('generar', () {
    test('generar: éxito guarda el resultado', () async {
      // Arrange
      final generado = _generado('OT-00001', creada: true);
      final generar = _FakeGenerar()..respuesta = Right(generado);
      final cubit = await _cubitCargado(generar: generar);

      // Act
      await cubit.generar('AQ2');

      // Assert
      expect(cubit.state.generados['AQ2'], generado);
      expect(cubit.state.mensaje, 'Requerimiento OT-00001 generado');
      expect(cubit.state.movimiento?.requerimientosGenerados, [generado]);
    });

    test('generar: éxito agregando a OT existente', () async {
      // Arrange
      final generar = _FakeGenerar()..respuesta = Right(_generado('OT-00007', creada: false));
      final cubit = await _cubitCargado(generar: generar);

      // Act
      await cubit.generar('AQ2');

      // Assert
      expect(cubit.state.mensaje, startsWith('Se agregó a'));
    });

    test('generar: falla muestra el error', () async {
      // Arrange
      final generar = _FakeGenerar()..respuesta = const Left(ValidationFailure('x'));
      final cubit = await _cubitCargado(generar: generar);

      // Act
      await cubit.generar('AQ2');

      // Assert
      expect(cubit.state.mensaje, 'x');
      expect(cubit.state.generandoSerie, isNull);
    });

    test('generar: no llama si no puede', () async {
      // Arrange
      final generar = _FakeGenerar();
      final cubit = await _cubitCargado(generar: generar);
      cubit.cambiarDetalle('AQ2', 'corto');

      // Act
      await cubit.generar('AQ2');

      // Assert
      expect(generar.llamadas, isEmpty);
    });

    test('generar: solo manda los elegidos', () async {
      // Arrange
      final generar = _FakeGenerar();
      final cubit = await _cubitCargado(generar: generar);
      cubit.alternarComponente('AQ2', 'hid_mangueras');

      // Act
      await cubit.generar('AQ2');

      // Assert
      expect(generar.llamadas, hasLength(1));
      expect(generar.llamadas.single.elegidos.map((h) => h.itemId).toList(), ['hid_fugas_aceite']);
    });
  });
}

// ------------------------------------------------------------------ Fakes

class _F {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// Responde fijo la propuesta del movimiento. Lo demás cae en noSuchMethod.
class _FakePreparar extends _F implements PrepararRequerimientosUseCase {
  Either<Failure, List<PropuestaRequerimiento>> respuesta = const Right([]);

  @override
  Future<Either<Failure, List<PropuestaRequerimiento>>> call(MovimientoMaquinaria m) async => respuesta;
}

/// Responde fijo y guarda cada llamada (hallazgos elegidos, descripción y extras).
class _FakeGenerar extends _F implements GenerarRequerimientoUseCase {
  Either<Failure, RequerimientoGenerado> respuesta = Right(_generado('OT-00001'));
  final List<_Llamada> llamadas = [];

  @override
  Future<Either<Failure, RequerimientoGenerado>> call(
    MovimientoMaquinaria m,
    PropuestaRequerimiento p, {
    required List<HallazgoInspeccion> elegidos,
    required String detalle,
    List<ArchivoAdjunto> evidenciasExtra = const [],
    required String usuarioNombre,
    required RolUsuario rol,
    DateTime? ahora,
  }) async {
    llamadas.add(_Llamada(elegidos, detalle, evidenciasExtra));
    return respuesta;
  }
}

class _Llamada {
  final List<HallazgoInspeccion> elegidos;
  final String detalle;
  final List<ArchivoAdjunto> extras;

  const _Llamada(this.elegidos, this.detalle, this.extras);
}

// ------------------------------------------------------------------ Helpers

/// Cubit de la pantalla con el movimiento dado y los casos de uso de preparar y generar.
GenerarRequerimientoCubit _cubit({
  required PrepararRequerimientosUseCase preparar,
  required GenerarRequerimientoUseCase generar,
  required MovimientoMaquinaria movimiento,
}) =>
    GenerarRequerimientoCubit(
      preparar: preparar,
      generar: generar,
      movimiento: movimiento,
      usuarioNombre: 'Supervisor Caracol',
      rol: RolUsuario.supervisor,
    );

/// Cubit ya cargado con dos componentes nuevos en AQ2 y una descripción válida.
Future<GenerarRequerimientoCubit> _cubitCargado({_FakeGenerar? generar}) async {
  final preparar = _FakePreparar()..respuesta = Right([_propuesta(nuevos: [_fugas, _mangueras])]);
  final cubit = _cubit(
    preparar: preparar,
    generar: generar ?? _FakeGenerar(),
    movimiento: _movConHallazgos([_fugas, _mangueras]),
  );
  addTearDown(cubit.close);
  await cubit.cargar();
  cubit.cambiarDetalle('AQ2', 'Revisar la bomba hidráulica');
  return cubit;
}

Set<String> _elegidos(GenerarRequerimientoCubit cubit, String serie) =>
    cubit.state.seleccion[serie] ?? const <String>{};

final _fugas = _hallazgo('hid_fugas_aceite', 'Fugas de aceite');
final _mangueras = _hallazgo('hid_mangueras', 'Mangueras');

HallazgoInspeccion _hallazgo(String itemId, String nombre) => HallazgoInspeccion(
      activo: TipoActivoMaquinaria.maquina,
      serie: 'AQ2',
      seccion: SeccionChecklist.hidraulico,
      itemId: itemId,
      nombre: nombre,
      estado: EstadoItem.malEstadoOperativo,
    );

PropuestaRequerimiento _propuesta({required List<HallazgoInspeccion> nuevos}) => PropuestaRequerimiento(
      grupo: GrupoHallazgos(activo: TipoActivoMaquinaria.maquina, serie: 'AQ2', hallazgos: nuevos),
    );

/// Movimiento de salida de la máquina AQ2 (horómetro y foto) con los hallazgos en su checklist.
MovimientoMaquinaria _movConHallazgos(
  List<HallazgoInspeccion> hallazgos, {
  List<RequerimientoGenerado> requerimientos = const [],
}) =>
    MovimientoMaquinaria(
      id: 'mov-1',
      codigo: 'MOV-00012',
      tipo: TipoMovimiento.salida,
      fecha: DateTime(2026, 1, 1, 8, 30),
      activos: const ActivosViaje(serieMaquina: 'AQ2'),
      horometro: 120.5,
      urlFotoHorometro: 'https://x/o/horometro.jpg',
      camaronera: 'EXPALSA',
      reporta: const PersonaMovimiento(uid: 'u1', nombre: 'Operador', rol: 'operador'),
      recibe: const PersonaMovimiento(uid: 'u2', nombre: 'Supervisor', rol: 'supervisor'),
      secciones: [
        SeccionInspeccion(
          seccion: SeccionChecklist.hidraulico,
          items: [
            for (final h in hallazgos)
              ItemInspeccion(
                itemId: h.itemId,
                nombre: h.nombre,
                estado: h.estado,
                evidenciasUrls: h.evidenciasUrls,
              ),
          ],
        ),
      ],
      resumen: const ResumenInspeccion(buenos: 0, malos: 0, noOperativos: 0, sinRevisar: 0),
      creadoEn: DateTime(2026, 1, 1, 8, 30),
      requerimientosGenerados: requerimientos,
    );

/// Requerimiento generado de la serie AQ2 con el código dado (cubre los dos componentes).
RequerimientoGenerado _generado(String ticketCodigo, {bool creada = true}) => RequerimientoGenerado(
      ticketId: ticketCodigo,
      ticketCodigo: ticketCodigo,
      activoTipo: 'maquina',
      serie: 'AQ2',
      creada: creada,
      itemIds: const ['hid_fugas_aceite', 'hid_mangueras'],
      fecha: DateTime(2026, 1, 2, 9),
    );

ArchivoAdjunto _archivo(String nombre, String tipoContenido) => ArchivoAdjunto(
      bytes: Uint8List.fromList([1, 2, 3]),
      nombre: nombre,
      tipoContenido: tipoContenido,
    );
