// test/features/tickets/dialogo_linea_proforma_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/tickets/domain/entities/repuesto_registrado_entity.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/widgets/dialogo_linea_proforma.dart';

void main() {
  group('DialogoLineaProforma', () {
    testWidgets('el repuesto queda fijo: sin campos de código, descripción ni unidad', (tester) async {
      // Arrange
      await tester.pumpWidget(_montar(_linea(), esNuevo: true, alResultado: (_) {}));

      // Act
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byKey(const Key('dialogo_linea_repuesto_fijo')), findsOneWidget);
      expect(find.text('BORNE PARA BATERIA'), findsOneWidget);
      expect(find.text('ELC000007 · UNIDAD'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Código'), findsNothing);
      expect(find.widgetWithText(TextField, 'Descripción *'), findsNothing);
      expect(find.widgetWithText(TextField, 'Costo unitario'), findsOneWidget);
    });

    testWidgets('guardar solo con el costo cambiado recalcula el PVP con el factor', (tester) async {
      // Arrange
      RepuestoRegistradoEntity? resultado;
      await tester.pumpWidget(_montar(_linea(), esNuevo: false, alResultado: (r) => resultado = r));
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();

      // Act
      await tester.enterText(find.widgetWithText(TextField, 'Costo unitario'), '10');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      // Assert
      expect(resultado, isNotNull);
      expect(resultado!.codigo, 'ELC000007');
      expect(resultado!.costoUnitario, closeTo(10, 0.0001));
      expect(resultado!.pvpUnitario, closeTo(20, 0.0001));
    });

    testWidgets('cantidad cero muestra error y no cierra', (tester) async {
      // Arrange
      RepuestoRegistradoEntity? resultado;
      await tester.pumpWidget(_montar(_linea(), esNuevo: false, alResultado: (r) => resultado = r));
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();

      // Act
      await tester.enterText(find.widgetWithText(TextField, 'Cantidad *'), '0');
      await tester.tap(find.text('Guardar'));
      await tester.pump();

      // Assert
      expect(find.text('La cantidad debe ser mayor que 0.'), findsOneWidget);
      expect(resultado, isNull);
    });
  });
}

Widget _montar(
  RepuestoRegistradoEntity linea, {
  required bool esNuevo,
  required void Function(RepuestoRegistradoEntity? r) alResultado,
}) {
  return MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () async {
              final r = await showDialog<RepuestoRegistradoEntity>(
                context: context,
                builder: (_) => DialogoLineaProforma(inicial: linea, esNuevo: esNuevo),
              );
              alResultado(r);
            },
            child: const Text('abrir'),
          ),
        ),
      ),
    ),
  );
}

RepuestoRegistradoEntity _linea() {
  return const RepuestoRegistradoEntity(
    codigo: 'ELC000007',
    descripcion: 'BORNE PARA BATERIA',
    cantidad: 2,
    costoUnitario: 5,
    pvpUnitario: 10,
  );
}
