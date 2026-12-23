// test/features/reportes/pasteles_estado_reporte_widget_test.dart
import 'dart:ui' show PointerDeviceKind;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/reportes/domain/entities/reporte_semanal_entity.dart';
import 'package:aquaspot_postventa/features/reportes/presentation/widgets/pasteles_estado_reporte_widget.dart';

void main() {
  Widget montar({
    required List<PastelEquipo> pasteles,
    (TipoEquipo? equipo, EstadoFacturacion estado)? filtroPastel,
    required void Function(TipoEquipo? equipo, EstadoFacturacion estado) onTocarPastel,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: PastelesEstadoReporteWidget(
            pasteles: pasteles,
            filtroPastel: filtroPastel,
            onTocarPastel: onTocarPastel,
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

  final pastelesPrueba = [
    const PastelEquipo(
      equipo: TipoEquipo.Cosechadora,
      conteos: {
        EstadoFacturacion.facturado: 5,
        EstadoFacturacion.conOvSinFacturar: 3,
        EstadoFacturacion.proformadoSinOv: 2,
        EstadoFacturacion.sinProforma: 1,
      },
      total: 11,
    ),
  ];

  group('PastelesEstadoReporteWidget', () {
    testWidgets('Hover NO filtra', (tester) async {
      // Arrange
      usarTamano(tester, const Size(1440, 900));
      var llamadas = 0;
      await tester.pumpWidget(
        montar(
          pasteles: pastelesPrueba,
          onTocarPastel: (_, _) => llamadas++,
        ),
      );

      final center = tester.getCenter(find.byType(PieChart).first);
      // Punto dentro de una porción real (no en el límite entre secciones ni
      // en el hueco central: centerSpaceRadius 46, anillo hasta ~75-82).
      final puntoEnSeccion = center + const Offset(0, 60);

      // Act
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      await gesture.moveTo(puntoEnSeccion);
      await tester.pump();

      // Assert
      expect(llamadas, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Tap SÍ filtra', (tester) async {
      // Arrange
      usarTamano(tester, const Size(1440, 900));
      var llamadas = 0;
      await tester.pumpWidget(
        montar(
          pasteles: pastelesPrueba,
          onTocarPastel: (_, _) => llamadas++,
        ),
      );

      // Act
      final center = tester.getCenter(find.byType(PieChart).first);
      // Mismo punto que "Hover NO filtra": dentro de una porción real.
      await tester.tapAt(center + const Offset(0, 60));
      await tester.pump();

      // Assert
      expect(llamadas, 1);
      expect(tester.takeException(), isNull);
    });
  });
}
