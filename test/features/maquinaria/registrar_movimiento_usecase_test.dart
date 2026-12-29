// test/features/maquinaria/registrar_movimiento_usecase_test.dart
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/datos_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/item_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/referencia_salida.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/respuesta_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/repositories/maquinaria_repository.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/capacidades_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/registrar_movimiento_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';
import 'respuestas_completas_helper.dart';

void main() {
  group('RegistrarMovimientoUseCase', () {
    group('call', () {
      test('call: datos inválidos', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository();
        final datos = _valido(sinFecha: true).copyWith(camaronera: '  ');

        // Act
        final resultado = await _registrar(repo, datos);

        // Assert
        expect(
          resultado,
          Left(ValidationFailure('La fecha es obligatoria.\nLa camaronera es obligatoria.')),
        );
        expect(repo.subidas, isEmpty);
        expect(repo.llamadasRegistro, 0);
      });

      test('call: flujo válido', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository();
        final datos = _valido();

        // Act
        final resultado = await _registrar(repo, datos);

        // Assert
        expect(repo.llamadasNuevoId, 1);
        expect(repo.subidas.length, 1);
        expect(repo.subidas.single.carpeta, 'horometro');
        expect(repo.subidas.single.movimientoId, 'mov-1');
        expect(repo.llamadasRegistro, 1);
        expect(resultado.isRight(), isTrue);
      });

      group('accesorios faltantes', () {
        const salioCon4 = ReferenciaSalida(items: {
          'acc_extensiones_hidraulicas': ItemInspeccion(
            itemId: 'acc_extensiones_hidraulicas',
            nombre: 'Extensiones hidráulicas',
            estado: EstadoItem.buenEstado,
            cantidad: 4,
          ),
        });

        DatosMovimiento retornoCon(int? cantidad, {TipoMovimiento tipo = TipoMovimiento.retorno}) =>
            _valido().copyWith(
              tipo: tipo,
              respuestas: {
                ..._respuestasValidas(),
                'acc_extensiones_hidraulicas': RespuestaItem(
                  itemId: 'acc_extensiones_hidraulicas',
                  estado: EstadoItem.buenEstado,
                  cantidad: cantidad,
                ),
              },
            );

        test('un retorno con menos piezas de las que salieron guarda el faltante', () async {
          final repo = _FakeMaquinariaRepository();
          final r = await _registrar(repo, retornoCon(3), referencia: salioCon4);
          expect(r.isRight(), isTrue);
          final f = repo.registrado!.accesoriosFaltantes.single;
          expect((f.itemId, f.salieron, f.vuelven, f.faltan),
              ('acc_extensiones_hidraulicas', 4, 3, 1));
        });

        test('si vuelven las mismas o más, no guarda faltantes', () async {
          for (final cantidad in [4, 5]) {
            final repo = _FakeMaquinariaRepository();
            await _registrar(repo, retornoCon(cantidad), referencia: salioCon4);
            expect(repo.registrado!.accesoriosFaltantes, isEmpty, reason: 'vuelven $cantidad');
          }
        });

        test('una salida nunca guarda faltantes', () async {
          final repo = _FakeMaquinariaRepository();
          await _registrar(repo, retornoCon(3, tipo: TipoMovimiento.salida), referencia: salioCon4);
          expect(repo.registrado!.accesoriosFaltantes, isEmpty);
        });

        test('sin referencia no hay con qué comparar', () async {
          final repo = _FakeMaquinariaRepository();
          await _registrar(repo, retornoCon(0));
          expect(repo.registrado!.accesoriosFaltantes, isEmpty);
        });

        test('un accesorio que no salió (No lleva, cantidad 0) no es faltante', () async {
          final repo = _FakeMaquinariaRepository();
          final noSalio = ReferenciaSalida(items: {
            'acc_extensiones_hidraulicas': salioCon4.items['acc_extensiones_hidraulicas']!
                .copyWith(cantidad: 0),
          });
          await _registrar(repo, retornoCon(0), referencia: noSalio);
          expect(repo.registrado!.accesoriosFaltantes, isEmpty);
        });
      });

      test('call: evidencias de componentes', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository();
        final datos = _valido().copyWith(
          respuestas: {
            ..._respuestasValidas(),
            'hid_fugas_aceite': RespuestaItem(
              itemId: 'hid_fugas_aceite',
              estado: EstadoItem.malEstadoOperativo,
              evidencias: [
                _archivo('fuga-1.jpg', 'image/jpeg'),
                _archivo('fuga-2.jpg', 'image/jpeg'),
              ],
            ),
          },
        );

        // Act
        final resultado = await _registrar(repo, datos);

        // Assert
        final deComponente =
            repo.subidas.where((s) => s.carpeta == 'componentes/hid_fugas_aceite');
        expect(deComponente.map((s) => s.nombre).toList(), ['fuga-1.jpg', 'fuga-2.jpg']);
        expect(_itemDe(repo.registrado!, 'hid_fugas_aceite').evidenciasUrls, [
          'https://test/componentes/hid_fugas_aceite/fuga-1.jpg',
          'https://test/componentes/hid_fugas_aceite/fuga-2.jpg',
        ]);
        expect(resultado.isRight(), isTrue);
      });

      test('call: ítems que no aplican', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository();
        final datos = _valido().copyWith(
          respuestas: {
            ..._respuestasValidas(),
            // ele_calibracion requiere báscula: no aplica a una AQ6.
            'ele_calibracion': RespuestaItem(
              itemId: 'ele_calibracion',
              estado: EstadoItem.buenEstado,
              evidencias: [_archivo('calibracion.jpg', 'image/jpeg')],
            ),
          },
        );

        // Act
        final resultado = await _registrar(repo, datos);

        // Assert
        expect(repo.subidas.map((s) => s.carpeta).toList(), ['horometro']);
        expect(resultado.isRight(), isTrue);
      });

      test('call: video final', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository();
        final datos = _valido().copyWith(
          videoFinal: _archivo('final.mp4', 'video/mp4'),
          duracionVideoFinal: const Duration(seconds: 30),
        );

        // Act
        final resultado = await _registrar(repo, datos);

        // Assert
        expect(repo.subidas.map((s) => s.carpeta).toList(), ['horometro', 'video']);
        expect(repo.registrado!.urlVideoFinal, 'https://test/video/final.mp4');
        expect(resultado.isRight(), isTrue);
      });

      test('call: falla una subida', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository()
          ..falloSubida = ServerFailure('falla la subida');
        final datos = _valido();

        // Act
        final resultado = await _registrar(repo, datos);

        // Assert
        expect(resultado, Left(ServerFailure('falla la subida')));
        expect(repo.llamadasRegistro, 0);
      });

      test('call: falla el registro', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository()
          ..falloRegistro = ServerFailure('falla el registro');
        final datos = _valido();

        // Act
        final resultado = await _registrar(repo, datos);

        // Assert
        expect(resultado, Left(ServerFailure('falla el registro')));
        expect(repo.llamadasRegistro, 1);
      });

      test('call: solo contador', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository();
        // Los datos traen la foto del horómetro, pero sin máquina no se sube.
        final datos = _valido().copyWith(
          activos: const ActivosViaje(serieContador: 'Contador AQUASPOT'),
          quitarHorometro: true,
          respuestas: respuestasCompletas(
            activos: const ActivosViaje(serieContador: 'Contador AQUASPOT'),
          ),
        );

        // Act
        final resultado = await _registrar(repo, datos);

        // Assert
        expect(resultado.isRight(), isTrue);
        expect(repo.subidas, isEmpty);
      });

      test('call: horómetro menor al último', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository();
        final datos = _valido().copyWith(horometro: 2600);

        // Act
        final resultado = await _registrar(repo, datos, ultimoHorometro: 2618);

        // Assert
        expect(
          resultado,
          Left(ValidationFailure(
            'El horómetro (2600) no puede ser menor al último registrado (2618).',
          )),
        );
        expect(repo.subidas, isEmpty);
      });
    });
  });
}

Future<Either<Failure, MovimientoMaquinaria>> _registrar(
  _FakeMaquinariaRepository repo,
  DatosMovimiento datos, {
  double? ultimoHorometro,
  ReferenciaSalida referencia = ReferenciaSalida.vacia,
}) =>
    RegistrarMovimientoUseCase(repo)(
      datos,
      capacidades: CapacidadesMaquinariaService.combinar(null),
      ultimoHorometro: ultimoHorometro,
      usuario: _reporta(),
      referencia: referencia,
      ahora: DateTime(2026, 1, 1),
    );

PersonaMovimiento _reporta() =>
    const PersonaMovimiento(uid: 'u1', nombre: 'Ana Reporta', rol: 'Supervisor');

PersonaMovimiento _recibe() =>
    const PersonaMovimiento(uid: 'u2', nombre: 'Luis Recibe', rol: 'Operador');

ArchivoAdjunto _archivo(String nombre, String tipoContenido) => ArchivoAdjunto(
      bytes: Uint8List.fromList([1]),
      nombre: nombre,
      tipoContenido: tipoContenido,
    );

ArchivoAdjunto _foto() => _archivo('horometro.jpg', 'image/jpeg');

/// Respuestas válidas para una AQ6: todos los ítems que le aplican (todos son obligatorios).
Map<String, RespuestaItem> _respuestasValidas() => respuestasCompletas();

/// Salida válida de una AQ6 (misma forma de datos que la validación de 1a).
DatosMovimiento _valido({bool sinFecha = false}) => DatosMovimiento(
      tipo: TipoMovimiento.salida,
      fecha: sinFecha ? null : DateTime(2026, 1, 1),
      activos: const ActivosViaje(serieMaquina: 'AQ6'),
      horometro: 2631,
      fotoHorometro: _foto(),
      camaronera: 'Camaronera Norte',
      reporta: _reporta(),
      recibe: _recibe(),
      respuestas: _respuestasValidas(),
    );

ItemInspeccion _itemDe(MovimientoMaquinaria m, String itemId) =>
    m.secciones.expand((s) => s.items).firstWhere((i) => i.itemId == itemId);

class _F {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Subida {
  final String nombre;
  final String movimientoId;
  final String carpeta;

  const _Subida(this.nombre, this.movimientoId, this.carpeta);
}

class _FakeMaquinariaRepository extends _F implements IMaquinariaRepository {
  int llamadasNuevoId = 0;
  final List<_Subida> subidas = [];
  int llamadasRegistro = 0;
  MovimientoMaquinaria? registrado;
  Failure? falloSubida;
  Failure? falloRegistro;

  @override
  String nuevoIdMovimiento() {
    llamadasNuevoId++;
    return 'mov-1';
  }

  @override
  Future<Either<Failure, String>> subirArchivo(
    ArchivoAdjunto archivo, {
    required String movimientoId,
    required String carpeta,
  }) async {
    subidas.add(_Subida(archivo.nombre, movimientoId, carpeta));
    final falla = falloSubida;
    if (falla != null) return Left(falla);
    return Right('https://test/$carpeta/${archivo.nombre}');
  }

  @override
  Future<Either<Failure, MovimientoMaquinaria>> registrarMovimiento(
    MovimientoMaquinaria m,
  ) async {
    llamadasRegistro++;
    registrado = m;
    final falla = falloRegistro;
    if (falla != null) return Left(falla);
    return Right(m.copyWith(codigo: 'MOV-00001'));
  }
}
