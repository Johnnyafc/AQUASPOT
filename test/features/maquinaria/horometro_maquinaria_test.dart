// test/features/maquinaria/horometro_maquinaria_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/services/horometro_maquinaria_service.dart';

void main() {
  group('HorometroMaquinariaService', () {
    group('HorometroMaquinariaService.validar', () {
      test('HorometroMaquinariaService.validar: igual al último es válido', () {
        // Arrange
        const double nuevo = 2618;
        const double ultimo = 2618;

        // Act
        final error = HorometroMaquinariaService.validar(nuevo, ultimo);

        // Assert
        expect(error, isNull);
      });
    });

    group('validar', () {
      test('validar: menor al último', () {
        // Arrange
        const double nuevo = 2600;
        const double ultimo = 2618;

        // Act
        final error = HorometroMaquinariaService.validar(nuevo, ultimo);

        // Assert
        expect(error, 'El horómetro (2600) no puede ser menor al último registrado (2618).');
      });

      test('validar: sin último registrado', () {
        // Arrange
        const double nuevo = 100;

        // Act
        final error = HorometroMaquinariaService.validar(nuevo, null);

        // Assert
        expect(error, isNull);
      });

      test('validar: negativo', () {
        // Arrange
        const double nuevo = -1;

        // Act
        final error = HorometroMaquinariaService.validar(nuevo, null);

        // Assert
        expect(error, 'El horómetro no puede ser negativo.');
      });

      test('validar: decimales', () {
        // Arrange
        const double nuevo = 2617.5;
        const double ultimo = 2618.5;

        // Act
        final error = HorometroMaquinariaService.validar(nuevo, ultimo);

        // Assert
        expect(error, 'El horómetro (2617.5) no puede ser menor al último registrado (2618.5).');
      });
    });
  });
}
