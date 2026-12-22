// test/features/maquinaria/regla_retorno_service_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/item_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/referencia_salida.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/respuesta_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/regla_retorno_service.dart';

void main() {
  group('ReglaRetornoService', () {
    group('puedeElegir', () {
      test('puedeElegir: sin estado de salida', () {
        // Arrange
        const EstadoItem? salida = null;

        // Act
        final puede = ReglaRetornoService.puedeElegir(salida, EstadoItem.buenEstado);

        // Assert
        expect(puede, isTrue);
      });

      test('puedeElegir: buen estado puede empeorar', () {
        // Arrange
        const salida = EstadoItem.buenEstado;

        // Act
        final puede = ReglaRetornoService.puedeElegir(salida, EstadoItem.noOperativo);

        // Assert
        expect(puede, isTrue);
      });

      test('puedeElegir: mal estado no puede mejorar', () {
        // Arrange
        const salida = EstadoItem.malEstadoOperativo;

        // Act
        final puede = ReglaRetornoService.puedeElegir(salida, EstadoItem.buenEstado);

        // Assert
        expect(puede, isFalse);
      });

      test('puedeElegir: mantener es válido', () {
        // Arrange
        const salida = EstadoItem.malEstadoOperativo;

        // Act
        final puede = ReglaRetornoService.puedeElegir(salida, EstadoItem.malEstadoOperativo);

        // Assert
        expect(puede, isTrue);
      });
    });

    group('permitidos', () {
      test('permitidos: de mal estado', () {
        // Arrange
        const salida = EstadoItem.malEstadoOperativo;

        // Act
        final permitidos = ReglaRetornoService.permitidos(salida);

        // Assert
        expect(permitidos, [EstadoItem.malEstadoOperativo, EstadoItem.noOperativo]);
      });

      test('permitidos: sin referencia', () {
        // Arrange
        const EstadoItem? sinReferencia = null;

        // Act
        final permitidos = ReglaRetornoService.permitidos(sinReferencia);

        // Assert
        expect(permitidos, [
          EstadoItem.buenEstado,
          EstadoItem.malEstadoOperativo,
          EstadoItem.noOperativo,
        ]);
      });
    });

    group('violaciones', () {
      test('violaciones: mejora un ítem', () {
        // Arrange
        const ref = ReferenciaSalida(items: {
          'hid_fugas_aceite': ItemInspeccion(
            itemId: 'hid_fugas_aceite',
            nombre: 'Fugas de aceite',
            estado: EstadoItem.malEstadoOperativo,
          ),
        });
        const respuestas = {
          'hid_fugas_aceite': RespuestaItem(
            itemId: 'hid_fugas_aceite',
            estado: EstadoItem.buenEstado,
          ),
        };

        // Act
        final mensajes = ReglaRetornoService.violaciones(respuestas, ref);

        // Assert
        expect(mensajes, [
          'No se puede mejorar "Fugas de aceite": salió en Mal estado operativo.',
        ]);
      });

      test('violaciones: sin violaciones', () {
        // Arrange
        const ref = ReferenciaSalida(items: {
          'hid_fugas_aceite': ItemInspeccion(
            itemId: 'hid_fugas_aceite',
            nombre: 'Fugas de aceite',
            estado: EstadoItem.malEstadoOperativo,
          ),
          'ele_luces': ItemInspeccion(
            itemId: 'ele_luces',
            nombre: 'Luces',
            estado: EstadoItem.buenEstado,
          ),
        });
        const respuestas = {
          'hid_fugas_aceite': RespuestaItem(
            itemId: 'hid_fugas_aceite',
            estado: EstadoItem.malEstadoOperativo,
          ),
          'ele_luces': RespuestaItem(
            itemId: 'ele_luces',
            estado: EstadoItem.noOperativo,
          ),
        };

        // Act
        final mensajes = ReglaRetornoService.violaciones(respuestas, ref);

        // Assert
        expect(mensajes, isEmpty);
      });

      test('violaciones: ignora ítems sin respuesta o sin referencia', () {
        // Arrange
        const ref = ReferenciaSalida(items: {
          'hid_fugas_aceite': ItemInspeccion(
            itemId: 'hid_fugas_aceite',
            nombre: 'Fugas de aceite',
            estado: EstadoItem.malEstadoOperativo,
          ),
        });
        const respuestas = <String, RespuestaItem>{};

        // Act
        final mensajes = ReglaRetornoService.violaciones(respuestas, ref);

        // Assert
        expect(mensajes, isEmpty);
      });
    });

    group('accesoriosFaltantes', () {
      test('accesoriosFaltantes: vuelven menos', () {
        // Arrange
        const ref = ReferenciaSalida(items: {
          'acc_extensiones_hidraulicas': ItemInspeccion(
            itemId: 'acc_extensiones_hidraulicas',
            nombre: 'Extensiones hidráulicas',
            estado: EstadoItem.buenEstado,
            cantidad: 4,
          ),
        });
        const respuestas = {
          'acc_extensiones_hidraulicas': RespuestaItem(
            itemId: 'acc_extensiones_hidraulicas',
            estado: EstadoItem.buenEstado,
            cantidad: 3,
          ),
        };

        // Act
        final mensajes = ReglaRetornoService.accesoriosFaltantes(respuestas, ref);

        // Assert
        expect(mensajes, ['Extensiones hidráulicas: salieron 4 y vuelven 3.']);
      });

      test('accesoriosFaltantes: vuelven igual o más', () {
        // Arrange
        const ref = ReferenciaSalida(items: {
          'acc_extensiones_hidraulicas': ItemInspeccion(
            itemId: 'acc_extensiones_hidraulicas',
            nombre: 'Extensiones hidráulicas',
            estado: EstadoItem.buenEstado,
            cantidad: 2,
          ),
        });
        const respuestas = {
          'acc_extensiones_hidraulicas': RespuestaItem(
            itemId: 'acc_extensiones_hidraulicas',
            estado: EstadoItem.buenEstado,
            cantidad: 2,
          ),
        };

        // Act
        final mensajes = ReglaRetornoService.accesoriosFaltantes(respuestas, ref);

        // Assert
        expect(mensajes, isEmpty);
      });
    });
  });
}
