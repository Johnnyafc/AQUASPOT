// test/features/solicitud_materiales/solicitud_materiales_service_test.dart
//
// Reglas de la Generación de solicitud de materiales: búsqueda por código y
// por descripción (palabras en cualquier orden, sin tildes ni mayúsculas),
// líneas (sumar repetidos, sin código), validación y nombre de archivo.

import 'package:aquaspot_postventa/features/inventario/domain/entities/item_inventario_entity.dart';
import 'package:aquaspot_postventa/features/solicitud_materiales/domain/entities/solicitud_materiales.dart';
import 'package:aquaspot_postventa/features/solicitud_materiales/domain/services/solicitud_materiales_service.dart';
import 'package:flutter_test/flutter_test.dart';

typedef S = SolicitudMaterialesService;

ItemInventarioEntity item(String codigo, String descripcion,
        {double stock = 10, double reservado = 0, String unidad = 'UNIDAD'}) =>
    ItemInventarioEntity(
      codigo: codigo,
      descripcion: descripcion,
      stockDisponible: stock,
      stockReservado: reservado,
      unidad: unidad,
      fechaActualizacion: DateTime(2026, 12, 1),
    );

void main() {
  final inventario = [
    item('FIL-001', 'ACEITE FILTRO HIDRÁULICO 10 MICRAS'),
    item('FIL-002', 'FILTRO DE COMBUSTIBLE'),
    item('SEL-100', 'SELLO MECÁNICO CARACOL'),
    item('ACE-15W40', 'ACEITE MOTOR 15W40 GALÓN', unidad: 'GLN'),
    item('15W', 'LUBRICANTE'),
  ];

  group('Buscar', () {
    test('sin texto no devuelve nada', () {
      expect(S.buscar(inventario, ''), isEmpty);
      expect(S.buscar(inventario, '   '), isEmpty);
    });

    test('por código', () {
      expect(S.buscar(inventario, 'SEL-100').map((i) => i.codigo), ['SEL-100']);
      expect(S.buscar(inventario, 'fil-00').map((i) => i.codigo), ['FIL-001', 'FIL-002']);
    });

    test('solo por descripción', () {
      expect(S.buscar(inventario, 'caracol').map((i) => i.codigo), ['SEL-100']);
    });

    test('varias palabras en cualquier orden', () {
      expect(S.buscar(inventario, 'filtro aceite').map((i) => i.codigo), ['FIL-001']);
      expect(S.buscar(inventario, 'aceite filtro').map((i) => i.codigo), ['FIL-001']);
    });

    test('sin tildes ni mayúsculas', () {
      expect(S.buscar(inventario, 'hidraulico').map((i) => i.codigo), ['FIL-001']);
      expect(S.buscar(inventario, 'MECANICO').map((i) => i.codigo), ['SEL-100']);
      expect(S.buscar(inventario, 'galon').map((i) => i.codigo), ['ACE-15W40']);
    });

    test('mezcla de código y descripción', () {
      expect(S.buscar(inventario, 'fil-002 combustible').map((i) => i.codigo), ['FIL-002']);
    });

    test('todas las palabras deben aparecer', () {
      expect(S.buscar(inventario, 'filtro caracol'), isEmpty);
    });

    test('el código exacto va primero, luego los que empiezan igual', () {
      expect(S.buscar(inventario, '15w').map((i) => i.codigo), ['15W', 'ACE-15W40']);
    });

    test('respeta el límite de resultados', () {
      final muchos = [for (var i = 0; i < 50; i++) item('COD-$i', 'TORNILLO $i')];
      expect(S.buscar(muchos, 'tornillo').length, S.limiteResultados);
      expect(S.buscar(muchos, 'tornillo', limite: 5).length, 5);
    });
  });

  group('Líneas', () {
    test('agregar un repuesto del inventario copia sus datos y su stock neto', () {
      final l = S.agregar(const [], item('FIL-001', 'FILTRO', stock: 10, reservado: 4, unidad: 'JGO'));
      expect(l.length, 1);
      expect(l.first.codigo, 'FIL-001');
      expect(l.first.unidad, 'JGO');
      expect(l.first.cantidad, 1);
      expect(l.first.stockDisponible, 6);
      expect(l.first.esSinCodigo, isFalse);
    });

    test('el mismo código se suma, sin importar mayúsculas', () {
      var l = S.agregar(const [], item('FIL-001', 'FILTRO'));
      l = S.agregar(l, item('fil-001', 'FILTRO'), cantidad: 2);
      expect(l.length, 1);
      expect(l.first.cantidad, 3);
    });

    test('unidad vacía del inventario usa UNIDAD', () {
      final l = S.agregar(const [], item('A', 'X', unidad: ' '));
      expect(l.first.unidad, 'UNIDAD');
    });

    test('sin código: se agrega y se suma si es el mismo', () {
      var l = S.agregarSinCodigo(const [], descripcion: ' Manguera 2" ', unidad: 'MTR', cantidad: 2);
      expect(l.first.esSinCodigo, isTrue);
      expect(l.first.descripcion, 'Manguera 2"');
      expect(l.first.stockDisponible, isNull);
      l = S.agregarSinCodigo(l, descripcion: 'MANGUERA 2"', unidad: 'mtr', cantidad: 3);
      expect(l.length, 1);
      expect(l.first.cantidad, 5);
    });

    test('al sumar decimales no arrastra error de coma flotante', () {
      var l = S.agregarSinCodigo(const [], descripcion: 'Cable', unidad: 'MTR', cantidad: 0.1);
      l = S.agregarSinCodigo(l, descripcion: 'Cable', unidad: 'MTR', cantidad: 0.2);
      expect(l.first.cantidad, 0.3);
      var c = S.agregar(const [], item('A', 'X'), cantidad: 0.1);
      c = S.agregar(c, item('A', 'X'), cantidad: 0.2);
      expect(c.first.cantidad, 0.3);
    });

    test('sin código con otra unidad es otra línea', () {
      var l = S.agregarSinCodigo(const [], descripcion: 'Cable', unidad: 'MTR');
      l = S.agregarSinCodigo(l, descripcion: 'Cable', unidad: 'ROLLO');
      expect(l.length, 2);
    });

    test('cambiar cantidad y quitar', () {
      var l = S.agregar(const [], item('A', 'X'));
      l = S.agregar(l, item('B', 'Y'));
      l = S.cambiarCantidad(l, 1, 7);
      expect(l[1].cantidad, 7);
      expect(S.cambiarCantidad(l, 5, 9), l);
      l = S.quitar(l, 0);
      expect(l.map((e) => e.codigo), ['B']);
      expect(S.quitar(l, -1), l);
    });

    test('parsear cantidad acepta coma y punto', () {
      expect(S.parsearCantidad('2'), 2);
      expect(S.parsearCantidad('2.5'), 2.5);
      expect(S.parsearCantidad(' 2,5 '), 2.5);
      expect(S.parsearCantidad(''), isNull);
      expect(S.parsearCantidad('abc'), isNull);
    });
  });

  group('Reglas', () {
    test('superaStock avisa solo con código y stock conocido', () {
      const conStock = LineaSolicitud(codigo: 'A', descripcion: 'X', cantidad: 5, stockDisponible: 3);
      const alcanza = LineaSolicitud(codigo: 'A', descripcion: 'X', cantidad: 3, stockDisponible: 3);
      const sinCodigo = LineaSolicitud(codigo: '', descripcion: 'X', cantidad: 99);
      expect(S.superaStock(conStock), isTrue);
      expect(S.superaStock(alcanza), isFalse);
      expect(S.superaStock(sinCodigo), isFalse);
    });

    test('validar: al menos una línea y cantidades mayores a 0', () {
      expect(S.validar(const []), isNotNull);
      expect(S.validar(const [LineaSolicitud(codigo: 'A', descripcion: 'X', cantidad: 0)]), contains('A'));
      expect(S.validar(const [LineaSolicitud(codigo: '', descripcion: 'Cable', cantidad: -1)]), contains('Cable'));
      expect(S.validar(const [LineaSolicitud(codigo: 'A', descripcion: 'X', cantidad: 1)]), isNull);
    });

    test('un pedido mayor al stock sí se puede generar', () {
      const l = LineaSolicitud(codigo: 'A', descripcion: 'X', cantidad: 50, stockDisponible: 1);
      expect(S.validar(const [l]), isNull);
    });
  });

  group('Salida', () {
    test('fecha dd/MM/yyyy', () {
      expect(S.formatearFecha(DateTime(2026, 12, 3, 14, 5)), '03/12/2026');
    });

    test('nombre del archivo', () {
      expect(S.nombreArchivo(DateTime(2026, 12, 3, 9, 7)), 'solicitud_materiales_20261203_0907.xlsx');
    });
  });
}
