// test/features/maquinaria/fila_historial_widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/fila_historial_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/fila_historial_widget.dart';

/// Fila de un retorno de la máquina: horómetro 112.5, horas 12.5 y dos hallazgos por defecto.
FilaHistorialActivo _filaRetorno({
  bool confirmada = true,
  double? horometro = 112.5,
  double? horasDelViaje = 12.5,
}) =>
    FilaHistorialActivo(
      movimientoId: 'mov-5',
      codigo: 'MOV-00005',
      tipo: TipoMovimiento.retorno,
      fecha: DateTime(2026, 3, 10, 8, 30),
      camaronera: 'EXPALSA',
      horometro: horometro,
      hallazgos: 2,
      confirmada: confirmada,
      requerimientos: 0,
      horasDelViaje: horasDelViaje,
    );

Widget _montar(FilaHistorialActivo fila) => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: FilaHistorialWidget(fila),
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
  group('FilaHistorialWidget', () {
    testWidgets('FilaHistorialWidget: muestra los datos', (tester) async {
      // Arrange
      _usarTamano(tester, const Size(360, 800));

      // Act
      await tester.pumpWidget(_montar(_filaRetorno()));

      // Assert
      expect(find.textContaining('MOV-00005'), findsOneWidget);
      expect(find.textContaining('Retorno'), findsOneWidget);
      expect(find.text('Horómetro: 112.5'), findsOneWidget);
      expect(find.text('Horas del viaje: 12.5'), findsOneWidget);
      expect(find.text('Hallazgos: 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('FilaHistorialWidget: confirmada y pendiente', (tester) async {
      // Arrange
      _usarTamano(tester, const Size(360, 800));

      // Act y Assert: confirmada
      await tester.pumpWidget(_montar(_filaRetorno(confirmada: true)));
      expect(find.text('Recepción confirmada'), findsOneWidget);

      // Act y Assert: pendiente
      await tester.pumpWidget(_montar(_filaRetorno(confirmada: false)));
      expect(find.text('Pendiente de confirmar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('FilaHistorialWidget: sin horómetro ni horas', (tester) async {
      // Arrange
      _usarTamano(tester, const Size(360, 800));

      // Act
      await tester.pumpWidget(_montar(_filaRetorno(horometro: null, horasDelViaje: null)));

      // Assert
      expect(find.textContaining('Horómetro'), findsNothing);
      expect(find.textContaining('Horas del viaje'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('FilaHistorialWidget: 360 px sin desbordes', (tester) async {
      // Arrange
      _usarTamano(tester, const Size(360, 800));

      // Act
      await tester.pumpWidget(_montar(_filaRetorno()));

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}
