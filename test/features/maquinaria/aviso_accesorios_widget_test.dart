// test/features/maquinaria/aviso_accesorios_widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/aviso_accesorios_widget.dart';

void main() {
  Widget montar(List<String> avisos) {
    return MaterialApp(
      home: Scaffold(
        body: Form(
          child: SingleChildScrollView(
            child: AvisoAccesoriosWidget(avisos),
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

  group('AvisoAccesoriosWidget', () {
    testWidgets('AvisoAccesoriosWidget: lista vacía', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));

      // Act
      await tester.pumpWidget(montar(const []));

      // Assert
      expect(find.text('Accesorios que no vuelven completos'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AvisoAccesoriosWidget: con avisos', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));

      // Act
      await tester.pumpWidget(montar([
        'Extensiones hidráulicas: salieron 4 y vuelven 3.',
        'Cadena de transmisión: salieron 2 y vuelven 1.',
      ]));

      // Assert
      expect(find.text('Accesorios que no vuelven completos'), findsOneWidget);
      expect(find.text('Extensiones hidráulicas: salieron 4 y vuelven 3.'), findsOneWidget);
      expect(find.text('Cadena de transmisión: salieron 2 y vuelven 1.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
