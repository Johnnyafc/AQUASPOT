// test/features/maquinaria/estado_activo_model_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/data/models/estado_activo_model.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';

void main() {
  group('EstadoActivoModel', () {
    group('aFirestore', () {
      test('aFirestore: omite nulos', () {
        // Arrange
        const estado = EstadoActivo(
          serie: 'AQ6',
          tipo: TipoActivoMaquinaria.maquina,
          ubicacion: UbicacionActivo.taller,
        );

        // Act
        final json = EstadoActivoModel.aFirestore(estado);

        // Assert
        expect(json, {'serie': 'AQ6', 'tipo': 'maquina', 'ubicacion': 'taller'});
      });
    });

    group('desdeFirestore', () {
      test('desdeFirestore: ida y vuelta', () {
        // Arrange
        final original = EstadoActivo(
          serie: 'AQ6',
          tipo: TipoActivoMaquinaria.maquina,
          ubicacion: UbicacionActivo.camaronera,
          camaronera: 'Camanglar',
          ultimoHorometro: 2631,
          ultimoMovimientoId: 'mov-1',
          ultimoMovimientoCodigo: 'MOV-00001',
          actualizadoEn: DateTime(2026, 1, 1),
        );

        // Act
        final resultado = EstadoActivoModel.desdeFirestore(
          EstadoActivoModel.aFirestore(original),
        );

        // Assert
        expect(resultado, original);
      });
    });
  });
}
