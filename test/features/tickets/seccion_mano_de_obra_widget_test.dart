// test/features/tickets/seccion_mano_de_obra_widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/horas_hombre_dashboard_entity.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/widgets/seccion_mano_de_obra_widget.dart';

void main() {
  Widget montar({
    required ResumenHorasHombre resumen,
    required bool verCostos,
    GlobalKey<FormState>? formKey,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: SeccionManoDeObraWidget(
              resumen: resumen,
              verCostos: verCostos,
            ),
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

  group('SeccionManoDeObraWidget', () {
    testWidgets('columnas y nombres', (tester) async {
      // Arrange - verCostos = true
      usarTamano(tester, const Size(1440, 900));
      await tester.pumpWidget(montar(resumen: _resumenEjemplo(), verCostos: true));
      await tester.tap(find.text('Por hacer'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Con horas'), findsOneWidget);
      expect(find.text('En proceso de trabajo'), findsOneWidget);
      expect(find.text('Antes de costos (sin OV)'), findsOneWidget);
      expect(find.text('Desde costos (con OV: costos, compras y bodega)'), findsOneWidget);
      expect(find.text('En el taller'), findsNothing);
      expect(find.textContaining('Valor'), findsWidgets);
      expect(find.textContaining(r'$'), findsWidgets);

      // Arrange - verCostos = false
      await tester.pumpWidget(montar(resumen: _resumenEjemplo(), verCostos: false));
      await tester.pumpAndSettle();

      // Assert
      expect(find.textContaining('Valor'), findsNothing);
      expect(find.textContaining(r'$'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('nota de paralelo', (tester) async {
      // Arrange
      usarTamano(tester, const Size(1440, 900));
      await tester.pumpWidget(montar(resumen: _resumenEjemplo(), verCostos: false));

      // Assert
      expect(
        find.textContaining('incluye los tickets en Compras o Bodega con el proyecto asignado'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('tooltips de etapa', (tester) async {
      // Arrange
      usarTamano(tester, const Size(1440, 900));
      final resumen = _resumenEjemplo(
        etapas: {
          EtapaTrabajo.antesDeCostos:
              const TotalEtapa(requerimientos: 0, conHoras: 0, horas: 0, valor: 0),
          EtapaTrabajo.despuesDeCostos:
              const TotalEtapa(requerimientos: 0, conHoras: 0, horas: 0, valor: 0),
          EtapaTrabajo.enProcesoTrabajo:
              const TotalEtapa(requerimientos: 3, conHoras: 2, horas: 10, valor: 250),
          EtapaTrabajo.terminado:
              const TotalEtapa(requerimientos: 0, conHoras: 0, horas: 0, valor: 0),
        },
      );
      await tester.pumpWidget(montar(resumen: resumen, verCostos: false));

      // Assert
      final tooltips = tester.widgetList<Tooltip>(find.byType(Tooltip));
      expect(
        tooltips.any((t) => t.message?.contains('suma de 2 tickets con horas-hombre') ?? false),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('sin dinero en tooltips', (tester) async {
      // Arrange
      usarTamano(tester, const Size(1440, 900));
      await tester.pumpWidget(montar(resumen: _resumenEjemplo(), verCostos: false));

      // Assert
      final tooltips = tester.widgetList<Tooltip>(find.byType(Tooltip));
      for (final tooltip in tooltips) {
        expect(tooltip.message, isNot(contains(r'$')));
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('administrador ve dinero', (tester) async {
      // Arrange - 360x800
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(montar(resumen: _resumenEjemplo(), verCostos: true));

      // Assert
      expect(find.textContaining('Valor'), findsWidgets);
      expect(find.textContaining(r'$'), findsWidgets);
      expect(tester.takeException(), isNull);

      // Arrange - 1440x900
      usarTamano(tester, const Size(1440, 900));
      await tester.pumpWidget(montar(resumen: _resumenEjemplo(), verCostos: true));

      // Assert
      expect(find.textContaining('Valor'), findsWidgets);
      expect(find.textContaining(r'$'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('otros roles no ven dinero', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(montar(resumen: _resumenEjemplo(), verCostos: false));

      // Assert
      expect(find.textContaining('Valor'), findsNothing);
      expect(find.textContaining(r'$'), findsNothing);
      expect(find.text('Requerimientos'), findsWidgets);
      expect(find.text('Horas-hombre'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Por hacer se despliega', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(montar(resumen: _resumenEjemplo(), verCostos: false));

      // Act - tocar 'Por hacer'
      await tester.tap(find.text('Por hacer'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Antes de costos (sin OV)'), findsOneWidget);
      expect(find.text('Desde costos (con OV)'), findsOneWidget);

      // Act - tocar otra vez
      await tester.tap(find.text('Por hacer'));
      await tester.pumpAndSettle();

      // Assert - se ocultan
      expect(find.text('Antes de costos (sin OV)'), findsNothing);
      expect(find.text('Desde costos (con OV)'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sin datos', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      final resumenSinDatos = _resumenEjemplo(
        totalHoras: 0.0,
        totalRequerimientos: 0,
        valorTotal: 0.0,
      );
      await tester.pumpWidget(montar(resumen: resumenSinDatos, verCostos: false));

      // Assert
      expect(
        find.text('No hay tickets con horas-hombre en el filtro actual.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}

ResumenHorasHombre _resumenEjemplo({
  double totalHoras = 20.0,
  int totalRequerimientos = 2,
  double valorTotal = 500.0,
  int totalConHoras = 2,
  int ticketsEnFiltro = 2,
  int evaluadosSinHoras = 0,
  int sinEvaluar = 0,
  int ticketsMantenimientoInterno = 0,
  double horasMantenimientoInterno = 0.0,
  Map<EtapaTrabajo, TotalEtapa>? etapas,
  List<TotalEquipo>? equipos,
  List<TotalActividad>? actividades,
  List<AvisoCobertura>? avisos,
}) {
  return ResumenHorasHombre(
    totalHoras: totalHoras,
    totalRequerimientos: totalRequerimientos,
    valorTotal: valorTotal,
    totalConHoras: totalConHoras,
    ticketsEnFiltro: ticketsEnFiltro,
    evaluadosSinHoras: evaluadosSinHoras,
    sinEvaluar: sinEvaluar,
    ticketsMantenimientoInterno: ticketsMantenimientoInterno,
    horasMantenimientoInterno: horasMantenimientoInterno,
    etapas: etapas ??
        {
          EtapaTrabajo.antesDeCostos:
              const TotalEtapa(requerimientos: 1, conHoras: 1, horas: 10, valor: 250),
          EtapaTrabajo.despuesDeCostos:
              const TotalEtapa(requerimientos: 1, conHoras: 1, horas: 10, valor: 250),
          EtapaTrabajo.enProcesoTrabajo:
              const TotalEtapa(requerimientos: 0, conHoras: 0, horas: 0, valor: 0),
          EtapaTrabajo.terminado:
              const TotalEtapa(requerimientos: 0, conHoras: 0, horas: 0, valor: 0),
        },
    equipos: equipos ??
        [
          const TotalEquipo(
            equipo: 'Caracol',
            requerimientos: 2,
            horas: 20,
          ),
        ],
    actividades: actividades ??
        [
          const TotalActividad(
            nombre: 'Soldadura',
            horas: 20,
            requerimientos: 2,
          ),
        ],
    avisos: avisos ?? [],
  );
}
