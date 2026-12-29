// test/features/tickets/panel_proforma_costos_widget_test.dart
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/catalogo/domain/entities/actividad_catalogo_entity.dart';
import 'package:aquaspot_postventa/features/catalogo/domain/entities/item_catalogo_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/actividad_evaluacion_seleccionada.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/proforma_costos_evaluacion_service.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/widgets/copy_icon_button_widget.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/widgets/panel_proforma_costos_evaluacion_widget.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/widgets/tabla_desplazable_widget.dart';

Widget _crearAppPrueba({required ResumenProformaCostos resumen, VoidCallback? onDescargar}) {
  return MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: PanelProformaCostosEvaluacionWidget(
          resumen: resumen,
          onDescargarExcel: onDescargar,
        ),
      ),
    ),
  );
}

void main() {
  late ResumenProformaCostos resumenPrueba;

  setUp(() {
    const itemEje = ItemCatalogoEntity(
      codigo: 'REP-001',
      descripcion: "EJE DE ACERO 1018 DIAMETRO 7''",
      unidad: 'PZA',
      cantidad: 2.0,
      costoUnitario: 7.49,
      factorPvp: 0.5,
      pvpUnitario: 14.98,
    );

    final actSel = ActividadEvaluacionSeleccionada(
      actividad: const ActividadCatalogoEntity(
        id: 'act_1',
        codigo: 'ACT-01',
        nombre: 'CAMBIO DE EJES Y BOCINAS',
        equipo: 'cosechadora',
        esVariable: false,
        horasHombre: 4.0,
      ),
      horasHombre: 4.0,
      observacion: 'Desgaste severo',
      itemsInternos: [itemEje],
    );

    resumenPrueba = ProformaCostosEvaluacionService.calcularDesdeSeleccion(
      actividades: [actSel],
    );
  });

  group('PanelProformaCostosEvaluacionWidget Widget Tests', () {
    testWidgets('Renderiza en resolución móvil (360x800) sin desbordamientos RenderFlex', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      bool descargaLlamada = false;

      await tester.pumpWidget(
        _crearAppPrueba(
          resumen: resumenPrueba,
          onDescargar: () => descargaLlamada = true,
        ),
      );
      await tester.pumpAndSettle();

      // Verificar 0 excepciones (cero overflow)
      expect(tester.takeException(), isNull);

      // Verificar componentes principales
      expect(find.text('Proforma de Costos y PVP (10 Columnas)'), findsOneWidget);
      expect(find.byKey(const Key('btn_copiar_tsv_proforma')), findsOneWidget);
      expect(find.byKey(const Key('btn_descargar_excel_proforma')), findsOneWidget);

      // Tap en botón de descarga
      await tester.tap(find.byKey(const Key('btn_descargar_excel_proforma')));
      await tester.pumpAndSettle();
      expect(descargaLlamada, isTrue);

      // Verificar tarjetas financieras
      expect(find.text('Total Operativo (PVP)'), findsOneWidget);
      expect(find.text('COSTO TOTAL'), findsWidgets);
      expect(find.text('UTILIDAD (\$)'), findsOneWidget);
      expect(find.text('% GANANCIA'), findsOneWidget);
    });

    testWidgets('Renderiza en resolución escritorio (1440x900) con todos los datos visibles', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(_crearAppPrueba(resumen: resumenPrueba));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text("EJE DE ACERO 1018 DIAMETRO 7''"), findsOneWidget);
      expect(find.text('MANO DE OBRA: CAMBIO DE EJES Y BOCINAS'), findsOneWidget);
      expect(find.text('Total General (PVP)'), findsOneWidget);
    });

    testWidgets('Tocar botón copiar TSV genera SnackBar sin errores', (tester) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      String? textoCopiado;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall methodCall) async {
          if (methodCall.method == 'Clipboard.setData') {
            final args = methodCall.arguments as Map?;
            textoCopiado = args?['text'] as String?;
            return null;
          }
          return null;
        },
      );

      await tester.pumpWidget(_crearAppPrueba(resumen: resumenPrueba));
      await tester.pumpAndSettle();

      final btnCopiar = find.byKey(const Key('btn_copiar_tsv_proforma'));
      expect(btnCopiar, findsOneWidget);

      await tester.ensureVisible(btnCopiar);
      await tester.tap(btnCopiar);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(textoCopiado, isNotNull);
      expect(textoCopiado, contains('CAMBIO DE EJES Y BOCINAS'));
      expect(find.text('Proforma copiada en formato TSV (10 columnas) para Excel'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Stress & Event Storm: ráfaga de >= 30 PointerScrollEvent con Stopwatch', (tester) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(_crearAppPrueba(resumen: resumenPrueba));
      await tester.pumpAndSettle();

      final scrollFinder = find.byType(SingleChildScrollView).first;
      expect(scrollFinder, findsOneWidget);

      final sw = Stopwatch()..start();
      const int numEventos = 40;

      for (int i = 0; i < numEventos; i++) {
        await tester.sendEventToBinding(
          PointerScrollEvent(
            position: const Offset(400, 300),
            scrollDelta: const Offset(0, 20),
          ),
        );
      }
      await tester.pump();
      sw.stop();

      // Debe completarse fluidamente sin excepciones ni deadlocks
      expect(tester.takeException(), isNull);
      expect(sw.elapsedMilliseconds, lessThan(3000));
    });

    testWidgets('Scrollbar y SelectionArea están presentes en la tabla y resumen', (tester) async {
      tester.view.physicalSize = const Size(800, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(_crearAppPrueba(resumen: resumenPrueba));
      await tester.pumpAndSettle();

      // Debe existir TablaDesplazableWidget
      expect(find.byType(TablaDesplazableWidget), findsOneWidget);

      // Debe existir Scrollbar horizontal interactivo
      final scrollbarFinder = find.descendant(
        of: find.byType(TablaDesplazableWidget),
        matching: find.byType(Scrollbar),
      );
      expect(scrollbarFinder, findsOneWidget);

      // Deben existir SelectionArea para permitir subrayar y copiar con mouse
      expect(find.byType(SelectionArea), findsWidgets);
    });

    testWidgets('Desplazamiento horizontal con barra de arrastre y flechas ◀ ▶', (tester) async {
      tester.view.physicalSize = const Size(600, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(_crearAppPrueba(resumen: resumenPrueba));
      await tester.pumpAndSettle();

      final barraFinder = find.byKey(const Key('barra_arrastre_horizontal_tabla'));
      expect(barraFinder, findsOneWidget);

      // Arrastrar con mouse horizontalmente
      await tester.drag(barraFinder, const Offset(-100, 0), kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Tocar flecha derecha ▶
      final btnDerecha = find.descendant(
        of: barraFinder,
        matching: find.byIcon(Icons.arrow_forward_ios),
      );
      expect(btnDerecha, findsOneWidget);
      await tester.tap(btnDerecha);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Tocar flecha izquierda ◀
      final btnIzquierda = find.descendant(
        of: barraFinder,
        matching: find.byIcon(Icons.arrow_back_ios_new),
      );
      expect(btnIzquierda, findsOneWidget);
      await tester.tap(btnIzquierda);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('Botones CopyIconButtonWidget en celdas y tarjetas copian datos al portapapeles', (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      String? ultimoCopiado;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall methodCall) async {
          if (methodCall.method == 'Clipboard.setData') {
            final args = methodCall.arguments as Map?;
            ultimoCopiado = args?['text'] as String?;
            return null;
          }
          return null;
        },
      );

      await tester.pumpWidget(_crearAppPrueba(resumen: resumenPrueba));
      await tester.pumpAndSettle();

      final copyButtons = find.byType(CopyIconButtonWidget);
      expect(copyButtons, findsWidgets);

      // Tocar el primer CopyIconButtonWidget
      await tester.ensureVisible(copyButtons.first);
      await tester.tap(copyButtons.first);
      await tester.pumpAndSettle();

      expect(ultimoCopiado, isNotNull);
      expect(tester.takeException(), isNull);
    });
  });
}
