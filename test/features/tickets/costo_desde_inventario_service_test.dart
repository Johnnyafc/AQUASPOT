// test/features/tickets/costo_desde_inventario_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/features/catalogo/domain/entities/item_catalogo_entity.dart';
import 'package:aquaspot_postventa/features/inventario/domain/entities/item_inventario_entity.dart';
import 'package:aquaspot_postventa/features/inventario/data/models/item_inventario_model.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/costo_desde_inventario_service.dart';

void main() {
  group('CostoDesdeInventarioService', () {
    final now = DateTime.now();

    test('aplica: solo Cosechadora, Contador y Bomba de transferencia', () {
      expect(CostoDesdeInventarioService.aplica('cosechadora'), isTrue);
      expect(CostoDesdeInventarioService.aplica('COSECHADORA'), isTrue);
      expect(CostoDesdeInventarioService.aplica('contador'), isTrue);
      expect(CostoDesdeInventarioService.aplica('bombaTransferencia'), isTrue);
      expect(CostoDesdeInventarioService.aplica('bomba_transferencia'), isTrue);
      expect(CostoDesdeInventarioService.aplica('caracol'), isFalse);
      expect(CostoDesdeInventarioService.aplica('alimentador'), isFalse);
    });

    test('mapaCostos: normaliza codigo, descarta null, 0, negativo, NaN y vacios', () {
      final inventario = [
        ItemInventarioEntity(codigo: ' hid00254 ', descripcion: 'Manguera', stockDisponible: 5, fechaActualizacion: now, costoUnitario: 67.645),
        ItemInventarioEntity(codigo: 'ELC01', descripcion: 'Relé', stockDisponible: 1, fechaActualizacion: now, costoUnitario: null),
        ItemInventarioEntity(codigo: 'ELC02', descripcion: 'Fusible', stockDisponible: 2, fechaActualizacion: now, costoUnitario: 0.0),
        ItemInventarioEntity(codigo: 'ELC03', descripcion: 'Cable', stockDisponible: 3, fechaActualizacion: now, costoUnitario: -12.5),
        ItemInventarioEntity(codigo: 'ELC04', descripcion: 'Switch', stockDisponible: 4, fechaActualizacion: now, costoUnitario: double.nan),
        ItemInventarioEntity(codigo: '   ', descripcion: 'Sin codigo', stockDisponible: 1, fechaActualizacion: now, costoUnitario: 50.0),
      ];

      final mapa = CostoDesdeInventarioService.mapaCostos(inventario);

      expect(mapa.length, 1);
      expect(mapa['HID00254'], 67.645);
    });

    test('aplicarAItem: inventario gana sobre catalogo y calcula PVP', () {
      final mapa = {'HID00254': 67.645};
      const itemCatalogo = ItemCatalogoEntity(
        codigo: 'hid00254',
        descripcion: 'Manguera Hidraulica',
        cantidad: 2.0,
        costoUnitario: 20.0,
        factorPvp: 0.5,
        pvpUnitario: 40.0,
      );

      final actualizado = CostoDesdeInventarioService.aplicarAItem(itemCatalogo, mapa);

      expect(actualizado.costoUnitario, 67.645);
      // PVP = 67.645 / (1 - 0.5) = 135.29
      expect(actualizado.pvpUnitario, 135.29);
      expect(actualizado.cantidad, 2.0); // No cambia la cantidad
    });

    test('aplicarAItem: respeta factor custom del item (ej 0.6)', () {
      final mapa = {'MOT01': 100.0};
      const itemCatalogo = ItemCatalogoEntity(
        codigo: 'MOT01',
        descripcion: 'Motor',
        factorPvp: 0.6,
      );

      final actualizado = CostoDesdeInventarioService.aplicarAItem(itemCatalogo, mapa);
      expect(actualizado.costoUnitario, 100.0);
      // PVP = Costo / Factor = 100 / 0.6 = 166.67
      expect(actualizado.pvpUnitario, 166.67);
      expect(actualizado.factorPvp, 0.6);
    });

    test('aplicarAItem: sin costo en inventario o codigo vacio devuelve el item identico', () {
      final mapa = {'HID00254': 67.645};
      const item1 = ItemCatalogoEntity(codigo: 'OTRO', descripcion: 'Item X', costoUnitario: 15.0);
      const item2 = ItemCatalogoEntity(codigo: '', descripcion: 'Sin SKU', costoUnitario: 10.0);

      expect(CostoDesdeInventarioService.aplicarAItem(item1, mapa), equals(item1));
      expect(CostoDesdeInventarioService.aplicarAItem(item2, mapa), equals(item2));
    });

    test('debeActualizarInventario: logica exacta de actualizacion', () {
      // inv null + eval 20 -> true
      expect(CostoDesdeInventarioService.debeActualizarInventario(costoInventario: null, costoEvaluacion: 20.0), isTrue);
      // inv 0 o negativo + eval 20 -> true
      expect(CostoDesdeInventarioService.debeActualizarInventario(costoInventario: 0.0, costoEvaluacion: 20.0), isTrue);
      expect(CostoDesdeInventarioService.debeActualizarInventario(costoInventario: -5.0, costoEvaluacion: 20.0), isTrue);
      // inv 67.645 + eval 67.645 -> false
      expect(CostoDesdeInventarioService.debeActualizarInventario(costoInventario: 67.645, costoEvaluacion: 67.645), isFalse);
      // inv 67.645 + eval 70.0 -> true
      expect(CostoDesdeInventarioService.debeActualizarInventario(costoInventario: 67.645, costoEvaluacion: 70.0), isTrue);
      // eval null, 0, negativo o NaN -> false
      expect(CostoDesdeInventarioService.debeActualizarInventario(costoInventario: null, costoEvaluacion: null), isFalse);
      expect(CostoDesdeInventarioService.debeActualizarInventario(costoInventario: null, costoEvaluacion: 0.0), isFalse);
      expect(CostoDesdeInventarioService.debeActualizarInventario(costoInventario: null, costoEvaluacion: -10.0), isFalse);
      expect(CostoDesdeInventarioService.debeActualizarInventario(costoInventario: null, costoEvaluacion: double.nan), isFalse);
    });

    test('ItemInventarioModel fromFirestore & toFirestore', () {
      final jsonConCosto = {
        'codigo': 'ELC000007',
        'descripcion': 'BORNE PARA BATERIA',
        'stockDisponible': 4,
        'costoUnitario': 5.451313,
        'fechaActualizacion': '2026-11-11T09:00:13.000',
      };

      final model = ItemInventarioModel.fromFirestore(jsonConCosto);
      expect(model.costoUnitario, 5.451313);

      final toFs = model.toFirestore();
      // toFirestore() NO debe contener costoUnitario para proteger Excel batch import
      expect(toFs.containsKey('costoUnitario'), isFalse);
      expect(toFs.containsKey('stockReservado'), isFalse);
    });
  });
}
