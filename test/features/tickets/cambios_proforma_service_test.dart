// test/features/tickets/cambios_proforma_service_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/tickets/domain/entities/actividad_registrada_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/cambio_material_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/repuesto_registrado_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/cambios_proforma_service.dart';

void main() {
  group('CambiosProformaService', () {
    group('diferenciasExtra', () {
      test('diferenciasExtra: agrega actividad', () {
        // Arrange
        final antes = <ActividadRegistradaEntity>[];
        final despues = [_act('CSC2', horas: 8)];

        // Act
        final cambios = _diferencias(antesActividades: antes, despuesActividades: despues);

        // Assert
        expect(cambios, hasLength(1));
        final c = cambios.single;
        expect(c.accion, 'agregoActividad');
        expect(c.codigo, 'CSC2');
        expect(c.cantidadDespues, closeTo(8.0, 0.0001));
        expect(c.lista, 'actividad');
      });

      test('diferenciasExtra: quita actividad', () {
        // Arrange
        final antes = [_act('CSC2', horas: 8)];
        final despues = <ActividadRegistradaEntity>[];

        // Act
        final cambios = _diferencias(antesActividades: antes, despuesActividades: despues);

        // Assert
        expect(cambios, hasLength(1));
        final c = cambios.single;
        expect(c.accion, 'quitoActividad');
        expect(c.cantidadAntes, closeTo(8.0, 0.0001));
      });

      test('diferenciasExtra: cambia horas', () {
        // Arrange
        final antes = [_act('CSC1', horas: 16)];
        final despues = [_act('CSC1', horas: 24)];

        // Act
        final cambios = _diferencias(antesActividades: antes, despuesActividades: despues);

        // Assert
        expect(cambios, hasLength(1));
        final c = cambios.single;
        expect(c.accion, 'cambioHoras');
        expect(c.cantidadAntes, closeTo(16.0, 0.0001));
        expect(c.cantidadDespues, closeTo(24.0, 0.0001));
      });

      test('diferenciasExtra: cambia costo y PVP', () {
        // Arrange
        final tallerAntes = [_rep('ELC1', 2, costo: 1.5, pvp: 3)];
        final tallerDespues = [_rep('ELC1', 2, costo: 2, pvp: 4)];

        // Act
        final cambios = _diferencias(tallerAntes: tallerAntes, tallerDespues: tallerDespues);

        // Assert
        expect(cambios, hasLength(1));
        final c = cambios.single;
        expect(c.accion, 'cambioPrecio');
        expect(c.detalle, 'Costo 1.50 → 2.00 · PVP 3.00 → 4.00');
      });

      test('diferenciasExtra: sin cambios', () {
        // Arrange
        final actividades = [_act('CSC1', horas: 16)];
        final taller = [_rep('ELC1', 2, costo: 1.5, pvp: 3)];

        // Act
        final cambios = _diferencias(
          antesActividades: actividades,
          despuesActividades: actividades,
          tallerAntes: taller,
          tallerDespues: taller,
        );

        // Assert
        expect(cambios, isEmpty);
      });

      test('diferenciasExtra: línea nueva no genera precio', () {
        // Arrange
        final tallerAntes = <RepuestoRegistradoEntity>[];
        final tallerDespues = [_rep('ELC1', 2, costo: 1, pvp: 2)];

        // Act
        final cambios = _diferencias(tallerAntes: tallerAntes, tallerDespues: tallerDespues);

        // Assert
        expect(cambios, isEmpty);
      });

      test('diferenciasExtra: solo cantidad no genera nada', () {
        // Arrange
        final tallerAntes = [_rep('ELC1', 2, costo: 1, pvp: 2)];
        final tallerDespues = [_rep('ELC1', 5, costo: 1, pvp: 2)];

        // Act
        final cambios = _diferencias(tallerAntes: tallerAntes, tallerDespues: tallerDespues);

        // Assert
        expect(cambios, isEmpty);
      });
    });
  });
}

// ---------------------------------------------------------------------------
// Helpers (valores fijos)
// ---------------------------------------------------------------------------

List<CambioMaterialEntity> _diferencias({
  List<ActividadRegistradaEntity> antesActividades = const [],
  List<ActividadRegistradaEntity> despuesActividades = const [],
  List<RepuestoRegistradoEntity> tallerAntes = const [],
  List<RepuestoRegistradoEntity> tallerDespues = const [],
}) {
  return CambiosProformaService.diferenciasExtra(
    antesActividades: antesActividades,
    despuesActividades: despuesActividades,
    tallerAntes: tallerAntes,
    tallerDespues: tallerDespues,
    momento: 'primeraCotizacion',
    usuarioNombre: 'Comercial',
    usuarioRol: 'comercial',
    fecha: DateTime(2026, 1, 1),
  );
}

ActividadRegistradaEntity _act(String codigo, {double horas = 0}) {
  return ActividadRegistradaEntity(
    codigo: codigo,
    nombre: 'Actividad $codigo',
    horasHombre: horas,
    observacion: '',
  );
}

RepuestoRegistradoEntity _rep(
  String codigo,
  double cantidad, {
  double? costo,
  double? pvp,
}) {
  return RepuestoRegistradoEntity(
    codigo: codigo,
    descripcion: 'Repuesto $codigo',
    cantidad: cantidad,
    costoUnitario: costo,
    pvpUnitario: pvp,
  );
}
