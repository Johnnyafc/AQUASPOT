// test/features/maquinaria/checklist_service_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/capacidades_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/checklist_maquinaria_service.dart';

void main() {
  group('ChecklistMaquinariaService', () {
    group('seccionesAplicables', () {
      test('seccionesAplicables: AQ6 sin caracol', () {
        // Arrange
        final caps = CapacidadesMaquinariaService.combinar(null);
        const activos = ActivosViaje(serieMaquina: 'AQ6');

        // Act
        final secciones = ChecklistMaquinariaService.seccionesAplicables(activos, caps);

        // Assert
        expect(secciones.map((s) => s.seccion).toList(), [
          SeccionChecklist.hidraulico,
          SeccionChecklist.electrico,
          SeccionChecklist.motorDiesel,
          SeccionChecklist.mecanico,
          SeccionChecklist.accesorios,
        ]);
        expect(_seccion(secciones, SeccionChecklist.electrico).items, hasLength(6));
        expect(_seccion(secciones, SeccionChecklist.mecanico).items, hasLength(8));
        expect(_seccion(secciones, SeccionChecklist.hidraulico).items, hasLength(9));
      });

      test('seccionesAplicables: AQ8 con báscula y neumático', () {
        // Arrange
        final caps = CapacidadesMaquinariaService.combinar(null);
        const activos = ActivosViaje(serieMaquina: 'AQ8');

        // Act
        final secciones = ChecklistMaquinariaService.seccionesAplicables(activos, caps);

        // Assert
        expect(secciones.map((s) => s.seccion), contains(SeccionChecklist.neumatico));
        expect(_seccion(secciones, SeccionChecklist.neumatico).items, hasLength(6));
        expect(_seccion(secciones, SeccionChecklist.electrico).items, hasLength(12));
        expect(_seccion(secciones, SeccionChecklist.mecanico).items, hasLength(15));
      });

      test('seccionesAplicables: máquina con caracol', () {
        // Arrange
        final caps = CapacidadesMaquinariaService.combinar(null);
        const activos = ActivosViaje(serieMaquina: 'AQ6', serieCaracol: 'AQ2');

        // Act
        final secciones = ChecklistMaquinariaService.seccionesAplicables(activos, caps);
        final tipos = secciones.map((s) => s.seccion).toList();

        // Assert
        expect(tipos, contains(SeccionChecklist.caracolYChute));
        expect(
          tipos.indexOf(SeccionChecklist.caracolYChute),
          lessThan(tipos.indexOf(SeccionChecklist.accesorios)),
        );
        expect(_seccion(secciones, SeccionChecklist.caracolYChute).items, hasLength(20));
      });

      test('seccionesAplicables: solo caracol de préstamo', () {
        // Arrange
        final caps = CapacidadesMaquinariaService.combinar(null);
        const activos = ActivosViaje(serieCaracol: 'CP3');

        // Act
        final secciones = ChecklistMaquinariaService.seccionesAplicables(activos, caps);

        // Assert
        expect(secciones.map((s) => s.seccion).toList(), [
          SeccionChecklist.caracolYChute,
          SeccionChecklist.accesorios,
        ]);
      });

      test('seccionesAplicables: solo contador', () {
        // Arrange
        final caps = CapacidadesMaquinariaService.combinar(null);
        const activos = ActivosViaje(serieContador: 'Contador AQUASPOT');

        // Act
        final secciones = ChecklistMaquinariaService.seccionesAplicables(activos, caps);

        // Assert
        expect(secciones.map((s) => s.seccion).toList(), [
          SeccionChecklist.accesorios,
          SeccionChecklist.contador,
        ]);
      });

      test('seccionesAplicables: máquina, caracol y contador', () {
        // Arrange
        final caps = CapacidadesMaquinariaService.combinar(null);
        const activos = ActivosViaje(
          serieMaquina: 'AQ6',
          serieCaracol: 'AQ2',
          serieContador: 'Contador AQUASPOT',
        );

        // Act
        final secciones = ChecklistMaquinariaService.seccionesAplicables(activos, caps);

        // Assert
        expect(secciones.map((s) => s.seccion).toList(), [
          SeccionChecklist.hidraulico,
          SeccionChecklist.electrico,
          SeccionChecklist.motorDiesel,
          SeccionChecklist.mecanico,
          SeccionChecklist.caracolYChute,
          SeccionChecklist.accesorios,
          SeccionChecklist.contador,
        ]);
      });

      test('seccionesAplicables: sin activos', () {
        // Arrange
        final caps = CapacidadesMaquinariaService.combinar(null);
        const activos = ActivosViaje();

        // Act
        final secciones = ChecklistMaquinariaService.seccionesAplicables(activos, caps);

        // Assert
        expect(secciones.map((s) => s.seccion).toList(), [SeccionChecklist.accesorios]);
      });

      test('seccionesAplicables: capacidades sobreescritas', () {
        // Arrange
        final caps = CapacidadesMaquinariaService.combinar({'AQ8': <String>[]});
        const activos = ActivosViaje(serieMaquina: 'AQ8');

        // Act
        final secciones = ChecklistMaquinariaService.seccionesAplicables(activos, caps);

        // Assert
        expect(secciones.map((s) => s.seccion), isNot(contains(SeccionChecklist.neumatico)));
        expect(_seccion(secciones, SeccionChecklist.electrico).items, hasLength(6));
        expect(_seccion(secciones, SeccionChecklist.mecanico).items, hasLength(8));
      });
    });

    group('obligatoriosAplicables', () {
      test('obligatoriosAplicables: AQ6 + caracol + contador', () {
        // Arrange
        final caps = CapacidadesMaquinariaService.combinar(null);
        const activos = ActivosViaje(
          serieMaquina: 'AQ6',
          serieCaracol: 'AQ2',
          serieContador: 'Contador AQUASPOT',
        );

        // Act
        final obligatorios = ChecklistMaquinariaService.obligatoriosAplicables(activos, caps);

        // Assert
        final todos = [
          for (final sec in ChecklistMaquinariaService.seccionesAplicables(activos, caps))
            for (final i in sec.items) i.id,
        ];
        expect(obligatorios.map((i) => i.id).toList(), todos);
        expect(todos, containsAll(['hid_nivel_aceite', 'car_carcasa', 'con_prueba_encendido', 'acc_codo_90']));
      });

      test('obligatoriosAplicables: AQ8 suma el de neumático', () {
        // Arrange
        final caps = CapacidadesMaquinariaService.combinar(null);
        const activos = ActivosViaje(serieMaquina: 'AQ8');

        // Act
        final ids = ChecklistMaquinariaService.obligatoriosAplicables(activos, caps)
            .map((i) => i.id)
            .toList();

        // Assert
        expect(ids, contains('neu_carga_tanque'));
        expect(ids.indexOf('neu_carga_tanque'), greaterThan(ids.indexOf('mec_patas')));
      });
    });
  });
}

/// Sección de la lista por tipo (falla con StateError si no aplica).
SeccionAplicable _seccion(List<SeccionAplicable> secciones, SeccionChecklist s) =>
    secciones.firstWhere((x) => x.seccion == s);
