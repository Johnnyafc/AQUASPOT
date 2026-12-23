// test/features/tickets/filtro_multiseleccion_widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/widgets/filtro_multiseleccion_widget.dart';

void main() {
  Widget montar({
    String etiqueta = 'Equipo',
    List<String> opciones = const ['Caracol', 'Cosechadora', 'Contador'],
    Set<String> seleccionados = const {},
    ValueChanged<Set<String>>? onCambio,
    GlobalKey<FormState>? formKey,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: FiltroMultiseleccionWidget(
              etiqueta: etiqueta,
              opciones: opciones,
              seleccionados: seleccionados,
              onCambio: onCambio ?? (_) {},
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

  group('FiltroMultiseleccionWidget', () {
    testWidgets('FiltroMultiseleccionWidget: texto de la caja', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      final formKey = GlobalKey<FormState>();

      // Act & Assert 1: sin selección -> 'Todos'
      await tester.pumpWidget(montar(
        seleccionados: const {},
        formKey: formKey,
      ));
      expect(find.text('Todos'), findsOneWidget);

      // Act & Assert 2: con 2 seleccionados -> '2 seleccionados'
      await tester.pumpWidget(montar(
        seleccionados: const {'Caracol', 'Contador'},
        formKey: formKey,
      ));
      expect(find.text('2 seleccionados'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('FiltroMultiseleccionWidget: marcar y aplicar', (tester) async {
      // Arrange
      for (final size in const [Size(360, 800), Size(1440, 900)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final formKey = GlobalKey<FormState>();
        Set<String>? recibidos;

        await tester.pumpWidget(montar(
          opciones: const ['Caracol', 'Cosechadora', 'Contador'],
          seleccionados: const {},
          onCambio: (s) => recibidos = s,
          formKey: formKey,
        ));

        // Act
        await tester.tap(find.byType(FiltroMultiseleccionWidget));
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(CheckboxListTile, 'Caracol'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(CheckboxListTile, 'Contador'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Aplicar'));
        await tester.pumpAndSettle();

        // Assert
        expect(recibidos, equals({'Caracol', 'Contador'}));
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('FiltroMultiseleccionWidget: seleccionar todo y buscar', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      final formKey = GlobalKey<FormState>();

      await tester.pumpWidget(montar(
        opciones: const ['Caracol', 'Cosechadora', 'Contador'],
        seleccionados: const {},
        formKey: formKey,
      ));

      // Act
      await tester.tap(find.byType(FiltroMultiseleccionWidget));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'cara');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Seleccionar todo'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();

      // Assert
      final tileCaracol = tester.widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, 'Caracol'));
      final tileCosechadora = tester.widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, 'Cosechadora'));
      expect(tileCaracol.value, isTrue);
      expect(tileCosechadora.value, isFalse);

      // 'Ninguno' vacía
      await tester.tap(find.text('Ninguno'));
      await tester.pumpAndSettle();

      final tileCaracolDespues = tester.widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, 'Caracol'));
      expect(tileCaracolDespues.value, isFalse);

      expect(tester.takeException(), isNull);
    });
  });
}
