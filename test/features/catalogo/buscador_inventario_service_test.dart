// test/features/catalogo/buscador_inventario_service_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/catalogo/domain/services/buscador_inventario_service.dart';
import 'package:aquaspot_postventa/features/inventario/domain/entities/item_inventario_entity.dart';

void main() {
  group('BuscadorInventarioService', () {
    group('buscar', () {
      test('buscar: palabras en cualquier orden', () {
        // Arrange
        final inv = [_item('ELC000007', 'BORNE PARA BATERIA'), _item('ELC000043', 'FUSIBLE 10 AMP')];

        // Act
        final r = BuscadorInventarioService.buscar(inv, 'bateria borne');

        // Assert
        expect(r.map((e) => e.codigo), ['ELC000007']);
      });

      test('buscar: sin importar tildes ni mayúsculas', () {
        // Arrange
        final inv = [_item('INS000145', 'TEFLÓN AMARILLO')];

        // Act
        final r = BuscadorInventarioService.buscar(inv, 'teflon AMARILLO');

        // Assert
        expect(r.map((e) => e.codigo), ['INS000145']);
      });

      test('buscar: por parte del código', () {
        // Arrange
        final inv = [_item('ELC000043', 'FUSIBLE 10 AMP'), _item('ELC000048', 'FUSIBLE DE 5 AMPERIOS')];

        // Act
        final r = BuscadorInventarioService.buscar(inv, 'elc00004');

        // Assert
        expect(r.map((e) => e.codigo), ['ELC000043', 'ELC000048']);
      });

      test('buscar: incluye repuestos sin stock', () {
        // Arrange
        final inv = [_item('OTR000012', 'CAJA PVC PASO', stock: 0)];

        // Act
        final r = BuscadorInventarioService.buscar(inv, 'caja pvc');

        // Assert
        expect(r.length, 1);
      });

      test('buscar: texto vacío no devuelve nada', () {
        // Arrange
        final inv = [_item('ELC000007', 'BORNE PARA BATERIA')];

        // Act
        final r = BuscadorInventarioService.buscar(inv, '   ');

        // Assert
        expect(r, isEmpty);
      });

      test('buscar: respeta el máximo de resultados', () {
        // Arrange
        final inv = [for (var i = 0; i < 60; i++) _item('COD$i', 'TORNILLO $i')];

        // Act
        final r = BuscadorInventarioService.buscar(inv, 'tornillo');

        // Assert
        expect(r.length, 50);
      });
    });
  });
}

ItemInventarioEntity _item(String codigo, String descripcion, {double stock = 1}) {
  return ItemInventarioEntity(
    codigo: codigo,
    descripcion: descripcion,
    stockDisponible: stock,
    fechaActualizacion: DateTime(2026, 1, 1),
  );
}
