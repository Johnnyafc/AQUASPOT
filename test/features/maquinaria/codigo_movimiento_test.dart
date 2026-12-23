// test/features/maquinaria/codigo_movimiento_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/services/codigo_movimiento_service.dart';

void main() {
  group('CodigoMovimientoService', () {
    group('codigo', () {
      test("codigo: 1 -> 'MOV-00001'", () {
        // Arrange
        const n = 1;

        // Act
        final resultado = CodigoMovimientoService.codigo(n);

        // Assert
        expect(resultado, 'MOV-00001');
      });

      test("codigo: 123 -> 'MOV-00123'", () {
        // Arrange
        const n = 123;

        // Act
        final resultado = CodigoMovimientoService.codigo(n);

        // Assert
        expect(resultado, 'MOV-00123');
      });

      test("codigo: 100000 -> 'MOV-100000'", () {
        // Arrange
        const n = 100000;

        // Act
        final resultado = CodigoMovimientoService.codigo(n);

        // Assert
        expect(resultado, 'MOV-100000');
      });
    });

    group('siguiente', () {
      test('siguiente: null -> 1', () {
        // Arrange
        const int? actual = null;

        // Act
        final resultado = CodigoMovimientoService.siguiente(actual);

        // Assert
        expect(resultado, 1);
      });

      test('siguiente: 9 -> 10', () {
        // Arrange
        const int actual = 9;

        // Act
        final resultado = CodigoMovimientoService.siguiente(actual);

        // Assert
        expect(resultado, 10);
      });
    });
  });
}
