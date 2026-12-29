// test/features/maquinaria/barra_guardar_widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/barra_guardar_widget.dart';

void main() {
  Widget montar({
    required bool puedeGuardar,
    required List<String> faltantes,
    required bool enviando,
    required VoidCallback onGuardar,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Form(
          child: SingleChildScrollView(
            child: BarraGuardarWidget(puedeGuardar, faltantes, enviando, onGuardar),
          ),
        ),
      ),
    );
  }

  void usarTamano(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('BarraGuardarWidget', () {
    testWidgets('BarraGuardarWidget: no puede guardar', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(montar(
        puedeGuardar: false,
        faltantes: const [
          'Nivel y estado del aceite hidráulico',
          'Luces',
          'Nivel de combustible',
          'Patas mecánicas',
        ],
        enviando: false,
        onGuardar: () {},
      ));

      // Assert
      expect(find.text('Faltan 4 campos obligatorios'), findsOneWidget);
      expect(find.text('Guardar salida'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('BarraGuardarWidget: puede guardar', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      var guardado = false;
      await tester.pumpWidget(montar(
        puedeGuardar: true,
        faltantes: const [],
        enviando: false,
        onGuardar: () => guardado = true,
      ));

      // Assert
      expect(find.text('Guardar salida'), findsOneWidget);

      // Act
      await tester.tap(find.text('Guardar salida'));
      await tester.pump();

      // Assert
      expect(guardado, isTrue);
      expect(tester.takeException(), isNull);
    });
  });
}
