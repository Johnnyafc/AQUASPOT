// test/features/maquinaria/tarjeta_sistema_widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_tarjeta_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/tarjeta_sistema_widget.dart';

void main() {
  Widget montar(ResumenTarjeta resumen) {
    return MaterialApp(
      home: Scaffold(
        body: Form(
          child: SingleChildScrollView(
            child: TarjetaSistemaWidget(resumen, () {}),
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

  group('TarjetaSistemaWidget', () {
    testWidgets('TarjetaSistemaWidget: obligatorio pendiente', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(montar(const ResumenTarjeta(
        seccion: SeccionChecklist.hidraulico,
        total: 8,
        respondidos: 3,
        hallazgos: 0,
        obligatoriosFaltantes: ['Nivel y estado del aceite hidráulico'],
        estado: EstadoTarjeta.pendiente,
      )));

      // Assert
      expect(find.textContaining('Falta:'), findsOneWidget);
      expect(find.textContaining('Nivel y estado del aceite hidráulico'), findsOneWidget);
      expect(find.text('Obligatorio'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TarjetaSistemaWidget: completa', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(montar(const ResumenTarjeta(
        seccion: SeccionChecklist.hidraulico,
        total: 8,
        respondidos: 8,
        hallazgos: 0,
        obligatoriosFaltantes: [],
        estado: EstadoTarjeta.completa,
      )));

      // Assert
      expect(find.textContaining('Falta:'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TarjetaSistemaWidget: con hallazgos', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(montar(const ResumenTarjeta(
        seccion: SeccionChecklist.hidraulico,
        total: 5,
        respondidos: 4,
        hallazgos: 2,
        obligatoriosFaltantes: [],
        estado: EstadoTarjeta.completa,
      )));

      // Assert
      expect(find.textContaining('2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
