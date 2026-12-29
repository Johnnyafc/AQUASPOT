// test/features/maquinaria/borrador_movimiento_service_test.dart
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/datos_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/respuesta_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/borrador_movimiento_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/borrador_repository.dart';

ArchivoAdjunto _archivo(String nombre, List<int> bytes) => ArchivoAdjunto(
      bytes: Uint8List.fromList(bytes),
      nombre: nombre,
      tipoContenido: 'image/jpeg',
    );

const _reporta = PersonaMovimiento(uid: 'u1', nombre: 'Ana Reporta', rol: 'tecnico');
const _recibe = PersonaMovimiento(uid: 'u2', nombre: 'Luis Recibe', rol: 'operador');

DatosMovimiento _completo() => DatosMovimiento(
      tipo: TipoMovimiento.retorno,
      fecha: DateTime(2026, 12, 1, 8, 30),
      activos: const ActivosViaje(serieMaquina: 'AQ6', serieCaracol: 'CP1'),
      horometro: 2631.5,
      fotoHorometro: _archivo('horometro.jpg', [1, 2, 3]),
      camaronera: 'Camaronera Norte',
      reporta: _reporta,
      recibe: _recibe,
      observaciones: 'Sin novedades',
      videoFinal: _archivo('final.mp4', [7, 7]),
      duracionVideoFinal: const Duration(seconds: 12),
      respuestas: {
        'hid_nivel_aceite': const RespuestaItem(
          itemId: 'hid_nivel_aceite',
          estado: EstadoItem.buenEstado,
        ),
        'ele_luces': RespuestaItem(
          itemId: 'ele_luces',
          estado: EstadoItem.malEstadoOperativo,
          comentario: 'Falla una luz',
          evidencias: [_archivo('luz.jpg', [4, 5]), _archivo('luz2.jpg', [6])],
        ),
        'acc_extensiones_hidraulicas': const RespuestaItem(
          itemId: 'acc_extensiones_hidraulicas',
          estado: EstadoItem.buenEstado,
          cantidad: 2,
        ),
      },
    );

void main() {
  group('BorradorMovimientoService', () {
    group('clave', () {
      test('clave: salida y retorno del mismo usuario van en borradores distintos', () {
        // Act
        final salida = BorradorMovimientoService.clave(TipoMovimiento.salida, 'u1');
        final retorno = BorradorMovimientoService.clave(TipoMovimiento.retorno, 'u1');

        // Assert
        expect(salida, 'draft_maquinaria_salida_u1');
        expect(retorno, 'draft_maquinaria_retorno_u1');
      });

      test('clave: dos usuarios no comparten borrador', () {
        // Act & Assert
        expect(
          BorradorMovimientoService.clave(TipoMovimiento.salida, 'u1'),
          isNot(BorradorMovimientoService.clave(TipoMovimiento.salida, 'u2')),
        );
      });
    });

    group('vacio', () {
      test('vacio: el formulario recién abierto (fecha y quien reporta) está vacío', () {
        // Arrange
        final datos = DatosMovimiento(fecha: DateTime(2026, 12, 1), reporta: _reporta);

        // Act & Assert
        expect(BorradorMovimientoService.vacio(datos), isTrue);
      });

      test('vacio: elegir un activo ya no es vacío', () {
        // Arrange
        const datos = DatosMovimiento(activos: ActivosViaje(serieMaquina: 'AQ6'));

        // Act & Assert
        expect(BorradorMovimientoService.vacio(datos), isFalse);
      });

      test('vacio: una observación escrita no es vacío', () {
        // Act & Assert
        expect(
          BorradorMovimientoService.vacio(const DatosMovimiento(observaciones: 'hola')),
          isFalse,
        );
      });

      test('vacio: espacios en blanco cuentan como vacío', () {
        // Act & Assert
        expect(
          BorradorMovimientoService.vacio(
            const DatosMovimiento(camaronera: '  ', observaciones: ' '),
          ),
          isTrue,
        );
      });

      test('vacio: una respuesta con estado no es vacío', () {
        // Arrange
        const datos = DatosMovimiento(respuestas: {
          'ele_luces': RespuestaItem(itemId: 'ele_luces', estado: EstadoItem.buenEstado),
        });

        // Act & Assert
        expect(BorradorMovimientoService.vacio(datos), isFalse);
      });

      test('vacio: una respuesta sin nada tampoco cuenta', () {
        // Arrange
        const datos = DatosMovimiento(respuestas: {
          'ele_luces': RespuestaItem(itemId: 'ele_luces'),
        });

        // Act & Assert
        expect(BorradorMovimientoService.vacio(datos), isTrue);
      });
    });

    group('aBorrador y desdeBorrador', () {
      test('ida y vuelta: conserva todos los datos, el punto donde iba y los archivos', () {
        // Arrange
        final original = _completo();

        // Act
        final borrador = BorradorMovimientoService.aBorrador(
          original,
          vista: 'seccion',
          seccionAbierta: 'electrico',
        );
        final recuperado = BorradorMovimientoService.desdeBorrador(borrador);

        // Assert
        expect(recuperado, isNotNull);
        expect(recuperado!.datos, original);
        expect(recuperado.datos.fotoHorometro!.bytes, [1, 2, 3]);
        expect(recuperado.datos.videoFinal!.bytes, [7, 7]);
        expect(recuperado.datos.duracionVideoFinal, const Duration(seconds: 12));
        expect(recuperado.datos.respuestas['ele_luces']!.evidencias.map((e) => e.bytes).toList(), [
          [4, 5],
          [6],
        ]);
        expect(recuperado.vista, 'seccion');
        expect(recuperado.seccionAbierta, 'electrico');
      });

      test('aBorrador: no guarda respuestas sin contenido', () {
        // Arrange
        const datos = DatosMovimiento(respuestas: {
          'ele_luces': RespuestaItem(itemId: 'ele_luces'),
        });

        // Act
        final borrador = BorradorMovimientoService.aBorrador(datos);

        // Assert
        expect(borrador.datos['respuestas'], isEmpty);
      });

      test('aBorrador: dos archivos con el mismo nombre y tamaño no se pisan', () {
        // Arrange
        final datos = DatosMovimiento(respuestas: {
          'ele_luces': RespuestaItem(
            itemId: 'ele_luces',
            estado: EstadoItem.noOperativo,
            evidencias: [_archivo('foto.jpg', [1, 1]), _archivo('foto.jpg', [1, 1])],
          ),
        });

        // Act
        final borrador = BorradorMovimientoService.aBorrador(datos);
        final recuperado = BorradorMovimientoService.desdeBorrador(borrador)!;

        // Assert
        expect(borrador.archivos.length, 2);
        expect(recuperado.datos.respuestas['ele_luces']!.evidencias.length, 2);
      });

      test('desdeBorrador: un archivo que ya no está se omite sin romper lo demás', () {
        // Arrange
        final borrador = BorradorMovimientoService.aBorrador(_completo());
        final incompleto = _borradorSinArchivos(borrador.datos);

        // Act
        final recuperado = BorradorMovimientoService.desdeBorrador(incompleto);

        // Assert
        expect(recuperado, isNotNull);
        expect(recuperado!.datos.fotoHorometro, isNull);
        expect(recuperado.datos.videoFinal, isNull);
        expect(recuperado.datos.duracionVideoFinal, isNull);
        expect(recuperado.datos.respuestas['ele_luces']!.evidencias, isEmpty);
        expect(recuperado.datos.camaronera, 'Camaronera Norte');
      });

      test('desdeBorrador: un borrador dañado devuelve null', () {
        // Arrange
        final borradorRoto = _borradorSinArchivos({'respuestas': 'no es una lista'});

        // Act & Assert
        expect(BorradorMovimientoService.desdeBorrador(borradorRoto), isNull);
      });

      test('desdeBorrador: un borrador sin vista abre en datos', () {
        // Act
        final recuperado = BorradorMovimientoService.desdeBorrador(
          _borradorSinArchivos({'tipo': 'salida', 'serieMaquina': 'AQ6'}),
        );

        // Assert
        expect(recuperado!.vista, 'datos');
        expect(recuperado.seccionAbierta, isNull);
        expect(recuperado.datos.activos.serieMaquina, 'AQ6');
      });
    });

    group('filtrarActivos', () {
      test('filtrarActivos: conserva los que siguen disponibles y quita los demás', () {
        // Act
        final activos = BorradorMovimientoService.filtrarActivos(
          const ActivosViaje(serieMaquina: 'AQ6', serieCaracol: 'CP1', serieContador: 'CT1'),
          maquinas: const ['AQ6', 'AQ8'],
          caracoles: const ['AQ2'],
          contadores: const ['CT1'],
        );

        // Assert
        expect(activos, const ActivosViaje(serieMaquina: 'AQ6', serieContador: 'CT1'));
      });

      test('filtrarActivos: sin activos no inventa ninguno', () {
        // Act
        final activos = BorradorMovimientoService.filtrarActivos(
          const ActivosViaje(),
          maquinas: const ['AQ6'],
          caracoles: const ['CP1'],
          contadores: const ['CT1'],
        );

        // Assert
        expect(activos.haySeleccion, isFalse);
      });
    });
  });
}

/// Un BorradorLocal con esos datos y sin archivos.
BorradorLocal _borradorSinArchivos(Map<String, dynamic> datos) => BorradorLocal(datos: datos);
