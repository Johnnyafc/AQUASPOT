// test/features/maquinaria/resumen_estado_widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/resumen_estado_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/resumen_estado_widget.dart';

Widget _montar(ResumenEstadoMaquinaria resumen) => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: ResumenEstadoWidget(resumen),
        ),
      ),
    );

void _usarTamano(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('ResumenEstadoWidget', () {
    testWidgets('ResumenEstadoWidget: muestra los cuatro indicadores', (tester) async {
      // Arrange
      _usarTamano(tester, const Size(360, 800));
      const resumen = ResumenEstadoMaquinaria(
        total: 6,
        enTaller: 2,
        enCamaronera: 3,
        sinRegistrar: 1,
        porCamaronera: {},
      );

      // Act
      await tester.pumpWidget(_montar(resumen));

      // Assert
      expect(find.text('Total'), findsOneWidget);
      expect(find.text('6'), findsOneWidget);
      expect(find.text('En bodega'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('En camaronera'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Sin registrar'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ResumenEstadoWidget: lista por camaronera', (tester) async {
      // Arrange
      _usarTamano(tester, const Size(360, 800));
      const resumen = ResumenEstadoMaquinaria(
        total: 3,
        enTaller: 0,
        enCamaronera: 3,
        sinRegistrar: 0,
        porCamaronera: {'Expalsa': 2, 'Songa': 1},
      );

      // Act
      await tester.pumpWidget(_montar(resumen));

      // Assert
      expect(find.text('Expalsa: 2'), findsOneWidget);
      expect(find.text('Songa: 1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ResumenEstadoWidget: 360 px sin desbordes', (tester) async {
      // Arrange: mismos datos que la lista por camaronera (la fila de la tabla solo fija el ancho).
      _usarTamano(tester, const Size(360, 800));
      const resumen = ResumenEstadoMaquinaria(
        total: 6,
        enTaller: 2,
        enCamaronera: 3,
        sinRegistrar: 1,
        porCamaronera: {'Expalsa': 2, 'Songa': 1},
      );

      // Act
      await tester.pumpWidget(_montar(resumen));

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}
