// test/features/tickets/origen_inspeccion_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/origen_inspeccion.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/origen_inspeccion_service.dart';

void main() {
  group('OrigenInspeccionService', () {
    group('agregarComponentes', () {
      test('agregarComponentes: crea el origen', () {
        // Arrange
        final nuevos = [_comp('A'), _comp('B')];

        // Act
        final resultado = OrigenInspeccionService.agregarComponentes(
          null,
          activoTipo: 'caracol',
          serie: 'CP1',
          nuevos: nuevos,
        );

        // Assert
        expect(resultado.activoTipo, 'caracol');
        expect(resultado.serie, 'CP1');
        expect(resultado.componentes, equals(nuevos));
      });

      test('agregarComponentes: suma sin repetir vigentes', () {
        // Arrange
        final actual = _origen([_comp('A')]);

        // Act
        final resultado = OrigenInspeccionService.agregarComponentes(
          actual,
          activoTipo: 'caracol',
          serie: 'CP1',
          nuevos: [_comp('A'), _comp('B')],
        );

        // Assert
        expect(resultado.componentes.map((c) => c.itemId).toList(), ['A', 'B']);
      });

      test('agregarComponentes: vuelve a agregar una pieza dada de baja', () {
        // Arrange
        final actual = _origen([_comp('A', baja: _baja())]);

        // Act
        final resultado = OrigenInspeccionService.agregarComponentes(
          actual,
          activoTipo: 'caracol',
          serie: 'CP1',
          nuevos: [_comp('A')],
        );

        // Assert
        final conA = resultado.componentes.where((c) => c.itemId == 'A').toList();
        expect(conA, hasLength(2));
        expect(conA.where((c) => !c.estaVigente), hasLength(1));
        expect(conA.where((c) => c.estaVigente), hasLength(1));
      });
    });

    group('darDeBaja', () {
      test('darDeBaja: marca la baja', () {
        // Arrange
        final origen = _origen([_comp('A')]);
        final baja = _baja(motivo: MotivoBajaComponente.falsaAlarma, nota: 'Revisado en taller');

        // Act
        final resultado = OrigenInspeccionService.darDeBaja(
          origen,
          itemId: 'A',
          movimientoId: 'mov-1',
          baja: baja,
        );

        // Assert
        expect(resultado.componentes.single.baja, equals(baja));
      });

      test('darDeBaja: ítem inexistente', () {
        // Arrange
        final origen = _origen([_comp('A')]);

        // Act
        final resultado = OrigenInspeccionService.darDeBaja(
          origen,
          itemId: 'zzz',
          movimientoId: 'mov-1',
          baja: _baja(),
        );

        // Assert
        expect(resultado, equals(origen));
      });

      test('darDeBaja: no pisa una baja previa', () {
        // Arrange
        final origen = _origen([_comp('A', baja: _baja(motivo: MotivoBajaComponente.duplicado))]);

        // Act
        final resultado = OrigenInspeccionService.darDeBaja(
          origen,
          itemId: 'A',
          movimientoId: 'mov-1',
          baja: _baja(motivo: MotivoBajaComponente.otro, nota: 'Segunda baja'),
        );

        // Assert
        expect(resultado.componentes.single.baja?.motivo, MotivoBajaComponente.duplicado);
      });
    });

    group('vigentes y todosDadosDeBaja', () {
      test('vigentes y todosDadosDeBaja: cuenta vigentes', () {
        // Arrange
        final origen = _origen([_comp('A'), _comp('B', baja: _baja())]);

        // Act
        final vigentes = OrigenInspeccionService.vigentes(origen);
        final todosDadosDeBaja = OrigenInspeccionService.todosDadosDeBaja(origen);

        // Assert
        expect(vigentes, hasLength(1));
        expect(todosDadosDeBaja, isFalse);
      });
    });

    group('todosDadosDeBaja', () {
      test('todosDadosDeBaja: todos dados de baja', () {
        // Arrange
        final origen = _origen([_comp('A', baja: _baja()), _comp('B', baja: _baja())]);

        // Act
        final resultado = OrigenInspeccionService.todosDadosDeBaja(origen);

        // Assert
        expect(resultado, isTrue);
      });
    });

    group('yaReportado', () {
      test('yaReportado: solo si está vigente', () {
        // Arrange
        final origen = _origen([_comp('A'), _comp('B', baja: _baja())]);

        // Act
        final conA = OrigenInspeccionService.yaReportado(origen, 'A');
        final conB = OrigenInspeccionService.yaReportado(origen, 'B');
        final sinOrigen = OrigenInspeccionService.yaReportado(null, 'A');

        // Assert
        expect(conA, isTrue);
        expect(conB, isFalse);
        expect(sinOrigen, isFalse);
      });
    });
  });
}

// ------------------------------------------------------------------ Helpers

ComponenteInspeccion _comp(String itemId, {BajaComponente? baja}) => ComponenteInspeccion(
      movimientoId: 'mov-1',
      movimientoCodigo: 'MOV-00012',
      itemId: itemId,
      nombre: 'Ítem $itemId',
      seccion: 'Caracol y chute',
      estado: 'malEstadoOperativo',
      baja: baja,
    );

OrigenInspeccion _origen(List<ComponenteInspeccion> componentes) => OrigenInspeccion(
      activoTipo: 'caracol',
      serie: 'CP1',
      componentes: componentes,
    );

BajaComponente _baja({MotivoBajaComponente motivo = MotivoBajaComponente.falsaAlarma, String nota = 'Nota'}) =>
    BajaComponente(
      motivo: motivo,
      nota: nota,
      porNombre: 'Admin',
      fecha: DateTime(2026, 1, 1),
    );
