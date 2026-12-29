// test/features/maquinaria/capacidades_maquinaria_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/capacidad_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/capacidades_maquinaria_service.dart';

typedef S = CapacidadesMaquinariaService;

void main() {
  group('CapacidadesMaquinariaService', () {
    group('por defecto', () {
      test('tiene: solo la AQ8 tiene báscula y neumático', () {
        // Arrange
        final caps = S.combinar(null);

        // Act / Assert
        expect(S.tiene(caps, 'AQ8', CapacidadActivo.bascula), isTrue);
        expect(S.tiene(caps, 'AQ8', CapacidadActivo.neumatico), isTrue);
        expect(S.tiene(caps, 'AQ6', CapacidadActivo.bascula), isFalse);
        expect(S.tiene(caps, 'AQ6', CapacidadActivo.neumatico), isFalse);
      });

      test('esPrestamo: CP1 a CP7 son de préstamo y los demás no', () {
        // Arrange
        final caps = S.combinar(null);

        // Act / Assert
        for (var i = 1; i <= 7; i++) {
          expect(S.esPrestamo(caps, 'CP$i'), isTrue, reason: 'CP$i');
        }
        expect(S.esPrestamo(caps, 'AQ2'), isFalse);
        expect(S.esPrestamo(caps, 'BT1'), isFalse);
      });

      test('tiene: ignora mayúsculas y espacios en la serie', () {
        // Arrange
        final caps = S.combinar(null);

        // Act / Assert
        expect(S.tiene(caps, ' aq8 ', CapacidadActivo.bascula), isTrue);
        expect(S.esPrestamo(caps, 'cp3'), isTrue);
      });

      test('tiene: una serie desconocida no tiene capacidades', () {
        // Arrange
        final caps = S.combinar(null);

        // Act / Assert
        expect(S.tiene(caps, 'ZZ99', CapacidadActivo.prestamo), isFalse);
      });
    });

    group('combinar con el documento de Firestore', () {
      test('combinar: una serie nueva se suma a las de por defecto', () {
        // Arrange
        final leido = {
          'AQ12': ['bascula'],
        };

        // Act
        final caps = S.combinar(leido);

        // Assert
        expect(S.tiene(caps, 'AQ12', CapacidadActivo.bascula), isTrue);
        expect(S.tiene(caps, 'AQ8', CapacidadActivo.bascula), isTrue);
      });

      test('combinar: lo que está en el documento reemplaza el valor por defecto', () {
        // Arrange
        final leido = {
          'AQ8': ['bascula'],
        };

        // Act
        final caps = S.combinar(leido);

        // Assert
        expect(S.tiene(caps, 'AQ8', CapacidadActivo.bascula), isTrue);
        expect(S.tiene(caps, 'AQ8', CapacidadActivo.neumatico), isFalse);
      });

      test('combinar: una lista vacía quita todas las capacidades', () {
        // Arrange
        final leido = {'AQ8': <String>[]};

        // Act
        final caps = S.combinar(leido);

        // Assert
        expect(S.tiene(caps, 'AQ8', CapacidadActivo.bascula), isFalse);
        expect(S.tiene(caps, 'AQ8', CapacidadActivo.neumatico), isFalse);
      });

      test('combinar: ignora textos de capacidad desconocidos y valores mal formados', () {
        // Arrange
        final leido = <String, dynamic>{
          'AQ6': ['bascula', 'inventada', 3],
          'AQ4': 'bascula',
          '  ': ['bascula'],
        };

        // Act
        final caps = S.combinar(leido);

        // Assert
        expect(caps['AQ6'], {CapacidadActivo.bascula});
        expect(caps.containsKey('AQ4'), isFalse);
        expect(caps.containsKey(''), isFalse);
      });

      test('combinar: el texto de capacidad ignora mayúsculas', () {
        // Arrange
        final leido = {
          'AQ2': ['BASCULA', ' Neumatico '],
        };

        // Act
        final caps = S.combinar(leido);

        // Assert
        expect(caps['AQ2'], {CapacidadActivo.bascula, CapacidadActivo.neumatico});
      });

      test('combinar: no modifica los valores por defecto compartidos', () {
        // Arrange / Act
        final caps = S.combinar({'AQ8': <String>[]});
        S.combinar(null);

        // Assert
        expect(caps['AQ8'], isEmpty);
        expect(S.defecto['AQ8'], {CapacidadActivo.bascula, CapacidadActivo.neumatico});
      });
    });
  });
}
