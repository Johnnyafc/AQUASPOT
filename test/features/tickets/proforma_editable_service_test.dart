// test/features/tickets/proforma_editable_service_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/catalogo/domain/entities/actividad_catalogo_entity.dart';
import 'package:aquaspot_postventa/features/catalogo/domain/entities/item_catalogo_entity.dart';
import 'package:aquaspot_postventa/features/inventario/domain/entities/item_inventario_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/actividad_registrada_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/repuesto_registrado_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/proforma_editable_service.dart';

void main() {
  group('ProformaEditableService', () {
    group('normalizar', () {
      test('normalizar: reparte todo en la primera actividad', () {
        // Arrange
        final actividades = [_act('CSC1'), _act('CSC2')];
        final taller = [_rep('ELC1', 2), _rep('ELC2', 1)];

        // Act
        final m = ProformaEditableService.normalizar(actividades: actividades, repuestosTaller: taller);

        // Assert
        expect(m.actividades[0].repuestos.length, 2);
        expect(_codigos(m.actividades[0].repuestos), ['ELC1', 'ELC2']);
        expect(m.actividades[1].repuestos, isEmpty);
        expect(m.adicionales, isEmpty);
      });

      test('normalizar: lo que no está en ninguna actividad se suma a la primera', () {
        // Arrange
        final actividades = [_act('CSC1', repuestos: [_rep('ELC1', 2)])];
        final taller = [_rep('ELC1', 2), _rep('ELC9', 3)];

        // Act
        final m = ProformaEditableService.normalizar(actividades: actividades, repuestosTaller: taller);

        // Assert
        expect(m.adicionales, isEmpty);
        expect(_codigos(m.actividades[0].repuestos), ['ELC1', 'ELC9']);
        expect(m.actividades[0].repuestos[1].cantidad, 3);
      });

      test('normalizar: misma clave se suma', () {
        // Arrange
        final actividades = [
          _act('CSC1', repuestos: [_rep('ELC19', 10), _rep('ELC19', 9)]),
        ];
        final taller = [_rep('ELC19', 10), _rep('ELC19', 9)];

        // Act
        final m = ProformaEditableService.normalizar(actividades: actividades, repuestosTaller: taller);

        // Assert
        expect(m.adicionales, isEmpty);
      });

      test('normalizar: cantidad mayor en el taller se suma a la línea de la actividad', () {
        // Arrange
        final actividades = [_act('CSC1', repuestos: [_rep('ELC1', 2)])];
        final taller = [_rep('ELC1', 5)];

        // Act
        final m = ProformaEditableService.normalizar(actividades: actividades, repuestosTaller: taller);

        // Assert
        expect(m.adicionales, isEmpty);
        expect(_codigos(m.actividades[0].repuestos), ['ELC1']);
        expect(m.actividades[0].repuestos.single.cantidad, 5);
      });

      test('normalizar: sin actividades', () {
        // Arrange
        final actividades = <ActividadRegistradaEntity>[];
        final taller = [_rep('ELC1', 2)];

        // Act
        final m = ProformaEditableService.normalizar(actividades: actividades, repuestosTaller: taller);

        // Assert
        expect(_codigos(m.adicionales), ['ELC1']);
        expect(m.adicionales.single.cantidad, 2);
        expect(m.actividades, isEmpty);
      });
    });

    group('repuestosTaller', () {
      test('repuestosTaller: aplana actividades y adicionales en orden', () {
        // Arrange
        final m = ProformaEditable(
          actividades: [
            _act('CSC1', repuestos: [_rep('ELC1', 2)]),
            _act('CSC2', repuestos: [_rep('ELC2', 1)]),
          ],
          adicionales: [_rep('ELC9', 3)],
        );

        // Act
        final lineas = ProformaEditableService.repuestosTaller(m);

        // Assert
        expect(_codigos(lineas), ['ELC1', 'ELC2', 'ELC9']);
      });

      test('repuestosTaller: omite cantidad 0', () {
        // Arrange
        final m = ProformaEditable(
          actividades: [
            _act('CSC1', repuestos: [_rep('ELC1', 0), _rep('ELC2', 1)]),
          ],
          adicionales: const [],
        );

        // Act
        final lineas = ProformaEditableService.repuestosTaller(m);

        // Assert
        expect(_codigos(lineas), ['ELC2']);
      });
    });

    group('totalHoras', () {
      test('totalHoras: suma las horas', () {
        // Arrange
        final actividades = [_act('CSC1', horas: 16), _act('CSC2', horas: 8)];

        // Act
        final total = ProformaEditableService.totalHoras(actividades);

        // Assert
        expect(total, closeTo(24.0, 0.0001));
      });
    });

    group('agregarActividad', () {
      test('agregarActividad: agrega al final', () {
        // Arrange
        final m = ProformaEditable(actividades: [_act('CSC1')], adicionales: const []);

        // Act
        final r = ProformaEditableService.agregarActividad(m, _act('CSC2'));

        // Assert
        expect(_codigosAct(r.actividades), ['CSC1', 'CSC2']);
      });

      test('agregarActividad: código repetido no agrega', () {
        // Arrange
        final m = ProformaEditable(actividades: [_act('CSC1')], adicionales: const []);

        // Act
        final r = ProformaEditableService.agregarActividad(m, _act(' csc1 '));

        // Assert
        expect(r.actividades.length, 1);
      });
    });

    group('quitarActividad', () {
      test('quitarActividad: quita por índice y sus repuestos salen', () {
        // Arrange
        final m = ProformaEditable(
          actividades: [
            _act('CSC1', repuestos: [_rep('ELC1', 2)]),
            _act('CSC2', repuestos: [_rep('ELC2', 1)]),
          ],
          adicionales: const [],
        );

        // Act
        final r = ProformaEditableService.quitarActividad(m, 0);

        // Assert
        expect(_codigosAct(r.actividades), ['CSC2']);
        expect(_codigos(ProformaEditableService.repuestosTaller(r)), ['ELC2']);
      });

      test('quitarActividad: índice inválido no cambia', () {
        // Arrange
        final m = ProformaEditable(actividades: [_act('CSC1')], adicionales: const []);

        // Act
        final r = ProformaEditableService.quitarActividad(m, 5);

        // Assert
        expect(r, equals(m));
      });
    });

    group('cambiarHoras', () {
      test('cambiarHoras: cambia las horas', () {
        // Arrange
        final m = ProformaEditable(
          actividades: [_act('CSC1', horas: 16), _act('CSC2', horas: 8)],
          adicionales: const [],
        );

        // Act
        final r = ProformaEditableService.cambiarHoras(m, 1, 12);

        // Assert
        expect(r.actividades[1].horasHombre, closeTo(12.0, 0.0001));
        expect(r.actividades[0].horasHombre, closeTo(16.0, 0.0001));
      });

      test('cambiarHoras: negativa no cambia', () {
        // Arrange
        final m = ProformaEditable(actividades: [_act('CSC1', horas: 16)], adicionales: const []);

        // Act
        final r = ProformaEditableService.cambiarHoras(m, 0, -1);

        // Assert
        expect(r, equals(m));
      });
    });

    group('agregarRepuesto', () {
      test('agregarRepuesto: a una actividad', () {
        // Arrange
        final m = ProformaEditable(
          actividades: [_act('CSC1', repuestos: [_rep('ELC1', 2)])],
          adicionales: const [],
        );

        // Act
        final r = ProformaEditableService.agregarRepuesto(m, 0, _rep('ELC2', 1));

        // Assert
        expect(_codigos(r.actividades[0].repuestos), ['ELC1', 'ELC2']);
      });

      test('agregarRepuesto: a adicionales', () {
        // Arrange
        final m = ProformaEditable(actividades: [_act('CSC1')], adicionales: const []);

        // Act
        final r = ProformaEditableService.agregarRepuesto(m, -1, _rep('ELC9', 3));

        // Assert
        expect(_codigos(r.adicionales), ['ELC9']);
        expect(r.adicionales.single.cantidad, 3);
      });

      test('agregarRepuesto: misma clave suma y conserva costo', () {
        // Arrange
        final m = ProformaEditable(
          actividades: [_act('CSC1', repuestos: [_rep('ELC1', 2, costo: 1.5)])],
          adicionales: const [],
        );

        // Act
        final r = ProformaEditableService.agregarRepuesto(m, 0, _rep('ELC1', 3));

        // Assert
        final lineas = r.actividades[0].repuestos;
        expect(lineas.length, 1);
        expect(lineas.single.codigo, 'ELC1');
        expect(lineas.single.cantidad, closeTo(5.0, 0.0001));
        expect(lineas.single.costoUnitario, closeTo(1.5, 0.0001));
      });

      test('agregarRepuesto: cantidad 0 no agrega', () {
        // Arrange
        final m = ProformaEditable(actividades: [_act('CSC1')], adicionales: const []);

        // Act
        final r = ProformaEditableService.agregarRepuesto(m, 0, _rep('ELC2', 0));

        // Assert
        expect(r, equals(m));
      });
    });

    group('modificarRepuesto', () {
      test('modificarRepuesto: reemplaza la línea', () {
        // Arrange
        final m = ProformaEditable(
          actividades: [_act('CSC1', repuestos: [_rep('ELC1', 2)])],
          adicionales: const [],
        );

        // Act
        final r = ProformaEditableService.modificarRepuesto(m, 0, 0, _rep('ELC1', 7, costo: 3));

        // Assert
        expect(r.actividades[0].repuestos[0].cantidad, closeTo(7.0, 0.0001));
        expect(r.actividades[0].repuestos[0].costoUnitario, closeTo(3.0, 0.0001));
      });
    });

    group('quitarRepuesto', () {
      test('quitarRepuesto: quita la línea', () {
        // Arrange
        final m = ProformaEditable(
          actividades: [_act('CSC1', repuestos: [_rep('ELC1', 1), _rep('ELC2', 1)])],
          adicionales: const [],
        );

        // Act
        final r = ProformaEditableService.quitarRepuesto(m, 0, 0);

        // Assert
        expect(_codigos(r.actividades[0].repuestos), ['ELC2']);
      });
    });

    group('conPrecio', () {
      test('conPrecio: costo y factor dan el PVP', () {
        // Arrange
        final r0 = _rep('ELC1', 1);

        // Act
        final r = ProformaEditableService.conPrecio(r0, costo: 10, factor: 0.5);

        // Assert
        expect(r.pvpUnitario, closeTo(20.0, 0.0001));
        expect(r.factorPvp, closeTo(0.5, 0.0001));
      });

      test('conPrecio: solo costo conserva el factor', () {
        // Arrange
        final r0 = _rep('ELC1', 1, factor: 0.4);

        // Act
        final r = ProformaEditableService.conPrecio(r0, costo: 10);

        // Assert
        expect(r.pvpUnitario, closeTo(25.0, 0.0001));
        expect(r.factorPvp, closeTo(0.4, 0.0001));
      });

      test('conPrecio: PVP manual recalcula el factor', () {
        // Arrange
        final r0 = _rep('ELC1', 1);

        // Act
        final r = ProformaEditableService.conPrecio(r0, costo: 10, pvp: 25);

        // Assert
        expect(r.factorPvp, closeTo(0.4, 0.0001));
        expect(r.pvpUnitario, closeTo(25.0, 0.0001));
      });
    });

    group('repuestoDesdeInventario', () {
      test('repuestoDesdeInventario: toma código, descripción, unidad y costo del inventario', () {
        // Arrange
        final item = ItemInventarioEntity(
          codigo: ' ELC000007 ',
          descripcion: 'BORNE PARA BATERIA',
          stockDisponible: 5,
          unidad: 'Unidad',
          fechaActualizacion: DateTime(2026, 1, 1),
          costoUnitario: 5.45,
        );

        // Act
        final r = ProformaEditableService.repuestoDesdeInventario(item, cantidad: 2);

        // Assert
        expect(r.codigo, 'ELC000007');
        expect(r.descripcion, 'BORNE PARA BATERIA');
        expect(r.unidad, 'UNIDAD');
        expect(r.cantidad, 2);
        expect(r.costoUnitario, closeTo(5.45, 0.0001));
        expect(r.factorPvp, 0.5);
        expect(r.pvpUnitario, closeTo(10.9, 0.0001));
      });

      test('repuestoDesdeInventario: sin costo en el inventario queda sin costo ni PVP', () {
        // Arrange
        final item = ItemInventarioEntity(
          codigo: 'OTR000012',
          descripcion: 'CAJA PVC PASO',
          stockDisponible: 0,
          fechaActualizacion: DateTime(2026, 1, 1),
        );

        // Act
        final r = ProformaEditableService.repuestoDesdeInventario(item);

        // Assert
        expect(r.cantidad, 1);
        expect(r.costoUnitario, isNull);
        expect(r.pvpUnitario, isNull);
      });

      test('repuestoDesdeInventario: unidad vacía usa UNIDAD y metro queda en mayúsculas', () {
        // Arrange
        final vacia = ItemInventarioEntity(
          codigo: 'A1',
          descripcion: 'X',
          stockDisponible: 1,
          unidad: '  ',
          fechaActualizacion: DateTime(2026, 1, 1),
        );
        final metro = vacia.copyWith(codigo: 'A2', unidad: 'Metro');

        // Act
        final rVacia = ProformaEditableService.repuestoDesdeInventario(vacia);
        final rMetro = ProformaEditableService.repuestoDesdeInventario(metro);

        // Assert
        expect(rVacia.unidad, 'UNIDAD');
        expect(rMetro.unidad, 'METRO');
      });
    });

    group('actividadDesdeCatalogo', () {
      test('actividadDesdeCatalogo: con repuestos internos', () {
        // Arrange
        final c = _cat(
          horas: 8,
          internos: const [
            ItemCatalogoEntity(codigo: 'ELC1', descripcion: 'TERMINAL', cantidad: 2),
            ItemCatalogoEntity(codigo: 'INS1', descripcion: 'CINTA', cantidad: 1),
          ],
        );

        // Act
        final a = ProformaEditableService.actividadDesdeCatalogo(c);

        // Assert
        expect(a.horasHombre, closeTo(8.0, 0.0001));
        expect(a.repuestos.length, 2);
        expect(a.incluye, 'Incluye: 2 TERMINAL, 1 CINTA.');
      });

      test('actividadDesdeCatalogo: horas variables usan las dadas', () {
        // Arrange
        final c = _cat(horas: null, variable: true);

        // Act
        final a = ProformaEditableService.actividadDesdeCatalogo(c, horas: 6);

        // Assert
        expect(a.horasHombre, closeTo(6.0, 0.0001));
      });

      test('actividadDesdeCatalogo: sin ítems', () {
        // Arrange
        final c = _cat(horas: 2, internos: const []);

        // Act
        final a = ProformaEditableService.actividadDesdeCatalogo(c);

        // Assert
        expect(a.incluye, isNull);
        expect(a.repuestos, isEmpty);
      });
    });
  });
}

// ---------------------------------------------------------------------------
// Helpers (valores fijos; los esperados de cada test van literales arriba)
// ---------------------------------------------------------------------------

ActividadRegistradaEntity _act(
  String codigo, {
  double horas = 0,
  List<RepuestoRegistradoEntity> repuestos = const [],
}) {
  return ActividadRegistradaEntity(
    codigo: codigo,
    nombre: 'Actividad $codigo',
    horasHombre: horas,
    observacion: '',
    repuestos: repuestos,
  );
}

RepuestoRegistradoEntity _rep(
  String codigo,
  double cantidad, {
  double? costo,
  double? pvp,
  double factor = 0.5,
}) {
  return RepuestoRegistradoEntity(
    codigo: codigo,
    descripcion: 'Repuesto $codigo',
    cantidad: cantidad,
    costoUnitario: costo,
    factorPvp: factor,
    pvpUnitario: pvp,
  );
}

ActividadCatalogoEntity _cat({
  double? horas,
  bool variable = false,
  List<ItemCatalogoEntity> internos = const [],
}) {
  return ActividadCatalogoEntity(
    id: 'cat_1',
    codigo: 'CSC1',
    nombre: 'Cambio de ejes',
    equipo: 'cosechadora',
    horasHombre: horas,
    esVariable: variable,
    itemsInternos: internos,
  );
}

List<String> _codigos(List<RepuestoRegistradoEntity> lineas) => lineas.map((r) => r.codigo).toList();

List<String> _codigosAct(List<ActividadRegistradaEntity> acts) => acts.map((a) => a.codigo).toList();
