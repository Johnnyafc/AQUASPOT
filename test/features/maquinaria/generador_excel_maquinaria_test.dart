// test/features/maquinaria/generador_excel_maquinaria_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tabla_reporte.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/services/generador_excel_maquinaria.dart';

void main() {
  group('generar', () {
    test('generar: devuelve un xlsx', () {
      // Arrange
      const resumen = TablaReporte(
        encabezados: ['Código', 'Tipo'],
        filas: [
          ['MOV-00001', 'Salida'],
          ['MOV-00002', 'Retorno'],
        ],
      );
      const detalle = TablaReporte(
        encabezados: ['Código', 'Ítem', 'Cantidad'],
        filas: [
          ['MOV-00001', 'Luces', 2],
          ['MOV-00002', 'Bomba', null],
        ],
      );

      // Act
      final bytes = GeneradorExcelMaquinaria.generar(resumen, detalle);

      // Assert
      expect(bytes, isNotEmpty);
      expect(String.fromCharCodes(bytes.take(2)), 'PK');
    });

    test('generar: tablas vacías', () {
      // Arrange
      const resumen = TablaReporte(encabezados: ['Código', 'Tipo'], filas: []);
      const detalle = TablaReporte(encabezados: ['Código', 'Ítem'], filas: []);

      // Act y Assert
      expect(() => GeneradorExcelMaquinaria.generar(resumen, detalle), returnsNormally);
      expect(GeneradorExcelMaquinaria.generar(resumen, detalle), isNotEmpty);
    });
  });
}
