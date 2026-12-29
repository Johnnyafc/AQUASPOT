// test/features/maquinaria/estado_y_tipo_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';

void main() {
  group('EstadoItem', () {
    group('EstadoItem.desdeTexto', () {
      test('EstadoItem.desdeTexto: acepta los textos del Excel', () {
        // Arrange
        const textos = ['BUEN ESTADO', 'mal estado operativo', ' MAL ESTADO ', 'NO OPERATIVO'];

        // Act
        final resultados = [for (final t in textos) EstadoItem.desdeTexto(t)];

        // Assert
        expect(resultados, [
          EstadoItem.buenEstado,
          EstadoItem.malEstadoOperativo,
          EstadoItem.malEstadoOperativo,
          EstadoItem.noOperativo,
        ]);
      });

      test('EstadoItem.desdeTexto: desconocido y no texto', () {
        // Arrange
        const entradas = <Object?>['xx', 5, null];

        // Act
        final resultados = [for (final t in entradas) EstadoItem.desdeTexto(t)];

        // Assert
        expect(resultados, [null, null, null]);
      });
    });

    test('EstadoItem: gravedad y hallazgo', () {
      // Arrange
      final estados = [EstadoItem.buenEstado, EstadoItem.malEstadoOperativo, EstadoItem.noOperativo];

      // Act
      final gravedades = [for (final e in estados) e.gravedad];
      final hallazgos = [for (final e in estados) e.esHallazgo];

      // Assert
      expect(gravedades, [0, 1, 2]);
      expect(hallazgos, [false, true, true]);
    });
  });

  group('TipoMovimiento', () {
    group('TipoMovimiento.desdeTexto', () {
      test('TipoMovimiento.desdeTexto: acepta etiqueta y name', () {
        // Arrange
        const entradas = <Object?>['Salida a camaronera', 'RETORNO', 'x'];

        // Act
        final resultados = [for (final t in entradas) TipoMovimiento.desdeTexto(t)];

        // Assert
        expect(resultados, [TipoMovimiento.salida, TipoMovimiento.retorno, null]);
      });
    });
  });

  group('SeccionChecklist', () {
    group('SeccionChecklist.origen', () {
      test('SeccionChecklist.origen: origen por sección', () {
        // Arrange
        const esperado = {
          SeccionChecklist.hidraulico: OrigenSeccion.maquina,
          SeccionChecklist.electrico: OrigenSeccion.maquina,
          SeccionChecklist.motorDiesel: OrigenSeccion.maquina,
          SeccionChecklist.mecanico: OrigenSeccion.maquina,
          SeccionChecklist.neumatico: OrigenSeccion.maquina,
          SeccionChecklist.caracolYChute: OrigenSeccion.caracol,
          SeccionChecklist.contador: OrigenSeccion.contador,
          SeccionChecklist.accesorios: OrigenSeccion.kit,
        };

        // Act
        final obtenido = {for (final s in SeccionChecklist.values) s: s.origen};

        // Assert
        expect(obtenido, esperado);
      });
    });
  });
}
