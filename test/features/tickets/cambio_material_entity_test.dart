// test/features/tickets/cambio_material_entity_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/tickets/domain/entities/cambio_material_entity.dart';

void main() {
  group('CambioMaterialEntity', () {
    group('toJson/fromJson', () {
      test('toJson/fromJson: ida y vuelta con detalle', () {
        // Arrange
        final c = _cambio(accion: 'cambioPrecio', detalle: 'x');

        // Act
        final json = c.toJson();
        final vuelta = CambioMaterialEntity.fromJson(json);

        // Assert
        expect(vuelta, equals(c));
      });
    });

    group('fromJson', () {
      test('fromJson: registro antiguo sin detalle', () {
        // Arrange
        final json = <String, dynamic>{
          'fecha': DateTime(2026, 1, 1).toIso8601String(),
          'usuarioNombre': 'Comercial',
          'usuarioRol': 'comercial',
          'accion': 'cambioPrecio',
          'codigo': 'ELC1',
          'descripcion': 'TERMINAL',
          'unidad': 'UNIDAD',
          'cantidadAntes': 2,
          'cantidadDespues': 2,
          'lista': 'taller',
          'momento': 'primeraCotizacion',
          // 'detalle' ausente
        };

        // Act
        final c = CambioMaterialEntity.fromJson(json);

        // Assert
        expect(c, isNotNull);
        expect(c!.detalle, isNull);
      });
    });

    group('accionTexto', () {
      test('accionTexto: textos nuevos', () {
        // Arrange
        final precio = _cambio(accion: 'cambioPrecio');
        final horas = _cambio(accion: 'cambioHoras');
        final agrego = _cambio(accion: 'agregoActividad');
        final quito = _cambio(accion: 'quitoActividad');

        // Act
        final textos = [precio.accionTexto, horas.accionTexto, agrego.accionTexto, quito.accionTexto];

        // Assert
        expect(textos, ['Cambió precio', 'Cambió horas', 'Agregó actividad', 'Quitó actividad']);
      });
    });
  });
}

// ---------------------------------------------------------------------------
// Helper (valores fijos)
// ---------------------------------------------------------------------------

CambioMaterialEntity _cambio({String accion = 'cambioPrecio', String? detalle}) {
  return CambioMaterialEntity(
    fecha: DateTime(2026, 1, 1),
    usuarioNombre: 'Comercial',
    usuarioRol: 'comercial',
    accion: accion,
    codigo: 'ELC1',
    descripcion: 'TERMINAL',
    unidad: 'UNIDAD',
    cantidadAntes: 2,
    cantidadDespues: 2,
    lista: 'taller',
    momento: 'primeraCotizacion',
    detalle: detalle,
  );
}
