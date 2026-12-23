// test/features/tickets/hallazgos_inspeccion_card_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/origen_inspeccion.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/widgets/hallazgos_inspeccion_card.dart';

void main() {
  group('HallazgosInspeccionCard', () {
    testWidgets('HallazgosInspeccionCard: lista los componentes', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(_montar(_origen()));

      // Act (ninguna: solo se dibuja)

      // Assert
      expect(find.textContaining('Fugas de aceite'), findsOneWidget);
      expect(find.textContaining('Mangueras'), findsOneWidget);
      expect(find.text('Mal estado operativo'), findsOneWidget);
      expect(find.text('No operativo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('HallazgosInspeccionCard: sin permiso no hay botones', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(_montar(_origen(), puedeDarDeBaja: false));

      // Act (ninguna: solo se dibuja)

      // Assert
      expect(find.text('Dar de baja'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('HallazgosInspeccionCard: con permiso hay botón por vigente', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      final origen = _origen(bajaPrimero: _baja(MotivoBajaComponente.duplicado));
      final tocados = <ComponenteInspeccion>[];
      await tester.pumpWidget(_montar(origen, puedeDarDeBaja: true, onDarDeBaja: tocados.add));

      // Act
      await tester.tap(find.byKey(const Key('baja_mov-1_hid_mangueras')));
      await tester.pump();

      // Assert
      expect(find.byKey(const Key('baja_mov-1_hid_fugas_aceite')), findsNothing);
      expect(find.text('Dar de baja'), findsOneWidget);
      expect(tocados, [origen.componentes[1]]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('HallazgosInspeccionCard: muestra la baja', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      final origen = _origen(bajaPrimero: _baja(MotivoBajaComponente.duplicado));
      await tester.pumpWidget(_montar(origen, puedeDarDeBaja: true, onDarDeBaja: (_) {}));

      // Act (ninguna: solo se dibuja)

      // Assert
      expect(find.text('Baja: Duplicado'), findsOneWidget);
      expect(find.byKey(const Key('baja_mov-1_hid_fugas_aceite')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('HallazgosInspeccionCard: 360 px sin desbordes', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(_montar(_origen(), puedeDarDeBaja: true, onDarDeBaja: (_) {}));

      // Act (ninguna: solo se dibuja)

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}

// ------------------------------------------------------------------ Helpers

/// Tamaño fijo del test (móvil 360x800) y reset al terminar.
void usarTamano(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Monta la tarjeta en MaterialApp > Scaffold > Form > SingleChildScrollView.
Widget _montar(
  OrigenInspeccion origen, {
  bool puedeDarDeBaja = false,
  void Function(ComponenteInspeccion)? onDarDeBaja,
}) =>
    MaterialApp(
      home: Scaffold(
        body: Form(
          child: SingleChildScrollView(
            child: HallazgosInspeccionCard(
              origen,
              puedeDarDeBaja: puedeDarDeBaja,
              onDarDeBaja: onDarDeBaja,
            ),
          ),
        ),
      ),
    );

/// Origen con dos componentes vigentes; [bajaPrimero] da de baja el primero.
OrigenInspeccion _origen({BajaComponente? bajaPrimero}) => OrigenInspeccion(
      activoTipo: 'maquina',
      serie: 'AQ2',
      componentes: [
        ComponenteInspeccion(
          movimientoId: 'mov-1',
          movimientoCodigo: 'MOV-00012',
          itemId: 'hid_fugas_aceite',
          nombre: 'Fugas de aceite',
          seccion: 'Sistema hidráulico',
          estado: 'malEstadoOperativo',
          baja: bajaPrimero,
        ),
        const ComponenteInspeccion(
          movimientoId: 'mov-1',
          movimientoCodigo: 'MOV-00012',
          itemId: 'hid_mangueras',
          nombre: 'Mangueras',
          seccion: 'Sistema hidráulico',
          estado: 'noOperativo',
        ),
      ],
    );

BajaComponente _baja(MotivoBajaComponente motivo) => BajaComponente(
      motivo: motivo,
      nota: '',
      porNombre: 'Supervisor Caracol',
      fecha: DateTime(2026, 1, 2),
    );
