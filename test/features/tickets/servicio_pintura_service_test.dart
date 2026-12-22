// test/features/tickets/servicio_pintura_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/servicio_pintura_service.dart';

void main() {
  group('ServicioPinturaService', () {
    group('esServicioPintura', () {
      test('esServicioPintura: Caracol + MO025', () {
        // Arrange
        const equipo = 'caracol';
        const codigo = 'MO025';

        // Act
        final resultado = ServicioPinturaService.esServicioPintura(
          equipo: equipo,
          codigo: codigo,
        );

        // Assert
        expect(resultado, true);
      });

      test('esServicioPintura: tolera mayúsculas/espacios', () {
        // Arrange
        const equipo = ' Caracol ';
        const codigo = ' mo025 ';

        // Act
        final resultado = ServicioPinturaService.esServicioPintura(
          equipo: equipo,
          codigo: codigo,
        );

        // Assert
        expect(resultado, true);
      });

      test('esServicioPintura: otro equipo con MO025', () {
        // Arrange
        const equipo = 'cosechadora';
        const codigo = 'MO025';

        // Act
        final resultado = ServicioPinturaService.esServicioPintura(
          equipo: equipo,
          codigo: codigo,
        );

        // Assert
        expect(resultado, false);
      });

      test('esServicioPintura: otra actividad de Caracol', () {
        // Arrange
        const equipo = 'caracol';
        const codigo = 'MO009';

        // Act
        final resultado = ServicioPinturaService.esServicioPintura(
          equipo: equipo,
          codigo: codigo,
        );

        // Assert
        expect(resultado, false);
      });
    });

    group('horasValidas', () {
      test('horasValidas: pintura con 0 horas', () {
        // Arrange
        const equipo = 'caracol';
        const codigo = 'MO025';
        const horasHombre = 0.0;

        // Act
        final resultado = ServicioPinturaService.horasValidas(
          equipo: equipo,
          codigo: codigo,
          horasHombre: horasHombre,
        );

        // Assert
        expect(resultado, true);
      });

      test('horasValidas: otra actividad con 0 horas', () {
        // Arrange
        const equipo = 'caracol';
        const codigo = 'MO009';
        const horasHombre = 0.0;

        // Act
        final resultado = ServicioPinturaService.horasValidas(
          equipo: equipo,
          codigo: codigo,
          horasHombre: horasHombre,
        );

        // Assert
        expect(resultado, false);
      });

      test('horasValidas: otra actividad con horas', () {
        // Arrange
        const equipo = 'caracol';
        const codigo = 'MO009';
        const horasHombre = 3.0;

        // Act
        final resultado = ServicioPinturaService.horasValidas(
          equipo: equipo,
          codigo: codigo,
          horasHombre: horasHombre,
        );

        // Assert
        expect(resultado, true);
      });

      test('horasValidas: MO025 de otro equipo con 0 horas', () {
        // Arrange
        const equipo = 'contador';
        const codigo = 'MO025';
        const horasHombre = 0.0;

        // Act
        final resultado = ServicioPinturaService.horasValidas(
          equipo: equipo,
          codigo: codigo,
          horasHombre: horasHombre,
        );

        // Assert
        expect(resultado, false);
      });
    });

    group('manoObraFijaTotal', () {
      test('manoObraFijaTotal: dos pinturas y una carcasa', () {
        // Arrange
        const equipo = 'caracol';
        const codigos = ['MO025', 'MO009', 'MO025'];

        // Act
        final resultado = ServicioPinturaService.manoObraFijaTotal(
          equipo: equipo,
          codigos: codigos,
        );

        // Assert
        expect(resultado, closeTo(500.0, 0.0001));
      });

      test('manoObraFijaTotal: sin pinturas', () {
        // Arrange
        const equipo = 'caracol';
        const codigos = ['MO009'];

        // Act
        final resultado = ServicioPinturaService.manoObraFijaTotal(
          equipo: equipo,
          codigos: codigos,
        );

        // Assert
        expect(resultado, closeTo(0.0, 0.0001));
      });

      test('manoObraFijaTotal: otro equipo', () {
        // Arrange
        const equipo = 'cosechadora';
        const codigos = ['MO025'];

        // Act
        final resultado = ServicioPinturaService.manoObraFijaTotal(
          equipo: equipo,
          codigos: codigos,
        );

        // Assert
        expect(resultado, closeTo(0.0, 0.0001));
      });
    });

    group('costoManoObra', () {
      test('costoManoObra: sin pintura = HH × 25', () {
        // Arrange
        const equipo = 'caracol';
        const totalHorasHombre = 4.0;
        const codigos = ['MO009'];

        // Act
        final resultado = ServicioPinturaService.costoManoObra(
          equipo: equipo,
          totalHorasHombre: totalHorasHombre,
          codigos: codigos,
        );

        // Assert
        expect(resultado, closeTo(100.0, 0.0001));
      });

      test('costoManoObra: pintura suma 250', () {
        // Arrange
        const equipo = 'caracol';
        const totalHorasHombre = 4.0;
        const codigos = ['MO009', 'MO025'];

        // Act
        final resultado = ServicioPinturaService.costoManoObra(
          equipo: equipo,
          totalHorasHombre: totalHorasHombre,
          codigos: codigos,
        );

        // Assert
        expect(resultado, closeTo(350.0, 0.0001));
      });

      test('costoManoObra: solo pintura (0 HH)', () {
        // Arrange
        const equipo = 'caracol';
        const totalHorasHombre = 0.0;
        const codigos = ['MO025'];

        // Act
        final resultado = ServicioPinturaService.costoManoObra(
          equipo: equipo,
          totalHorasHombre: totalHorasHombre,
          codigos: codigos,
        );

        // Assert
        expect(resultado, closeTo(250.0, 0.0001));
      });

      test('costoManoObra: otro equipo no suma', () {
        // Arrange
        const equipo = 'contador';
        const totalHorasHombre = 4.0;
        const codigos = ['MO025'];

        // Act
        final resultado = ServicioPinturaService.costoManoObra(
          equipo: equipo,
          totalHorasHombre: totalHorasHombre,
          codigos: codigos,
        );

        // Assert
        expect(resultado, closeTo(100.0, 0.0001));
      });
    });
  });
}
