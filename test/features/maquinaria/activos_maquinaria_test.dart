// test/features/maquinaria/activos_maquinaria_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/services/activos_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/mantenimiento_interno_entity.dart'
    show TipoActivoMantenimiento;
import 'package:aquaspot_postventa/features/tickets/domain/services/formulario_mantenimiento_service.dart'
    show CatalogoActivos;

void main() {
  group('ActivosMaquinariaService', () {
    group('maquinas', () {
      test('ActivosMaquinariaService.maquinas: une cosechadora y bomba sin repetir', () {
        // Arrange
        const CatalogoActivos catalogo = {
          TipoActivoMantenimiento.cosechadora: ['AQ2', 'BT1', 'aq2'],
          TipoActivoMantenimiento.bombaTransferencia: ['BT1', 'BT2'],
        };

        // Act
        final resultado = ActivosMaquinariaService.maquinas(catalogo);

        // Assert
        expect(resultado, ['AQ2', 'BT1', 'BT2']);
      });
    });

    group('caracoles', () {
      test('caracoles: quita vacíos y repetidos', () {
        // Arrange
        const CatalogoActivos catalogo = {
          TipoActivoMantenimiento.caracol: ['AQ8', ' ', 'AQ8', 'CP1'],
        };

        // Act
        final resultado = ActivosMaquinariaService.caracoles(catalogo);

        // Assert
        expect(resultado, ['AQ8', 'CP1']);
      });
    });

    group('contadores', () {
      test('contadores: lista de contador', () {
        // Arrange
        const CatalogoActivos catalogo = {
          TipoActivoMantenimiento.contador: ['Contador AQUASPOT'],
        };

        // Act
        final resultado = ActivosMaquinariaService.contadores(catalogo);

        // Assert
        expect(resultado, ['Contador AQUASPOT']);
      });
    });
  });
}
