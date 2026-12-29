// test/features/tickets/filtros_flotantes_widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/widgets/filtros_flotantes_widget.dart';

void main() {
  Widget montar({
    required ScrollController controller,
    required GlobalKey claveOriginal,
    int filtrosActivos = 0,
    VoidCallback? onLimpiar,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: FiltrosFlotantesWidget(
          controller: controller,
          claveOriginal: claveOriginal,
          filtros: const Text('PANEL'),
          filtrosActivos: filtrosActivos,
          onLimpiar: onLimpiar ?? () {},
          child: SingleChildScrollView(
            controller: controller,
            child: Column(
              children: [
                const SizedBox(height: 100),
                KeyedSubtree(
                  key: claveOriginal,
                  child: const Text('PANEL'),
                ),
                const SizedBox(height: 3000),
              ],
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

  group('FiltrosFlotantesWidget', () {
    testWidgets('sin scroll no hay copia fija', (tester) async {
      // Arrange
      usarTamano(tester, const Size(1440, 900));
      final controller = ScrollController();
      addTearDown(controller.dispose);
      final claveOriginal = GlobalKey();

      await tester.pumpWidget(montar(
        controller: controller,
        claveOriginal: claveOriginal,
      ));
      await tester.pump();

      // Assert
      expect(find.byKey(const ValueKey('filtros_flotantes_fijos')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('aparece al bajar', (tester) async {
      // Arrange
      usarTamano(tester, const Size(1440, 900));
      final controller = ScrollController();
      addTearDown(controller.dispose);
      final claveOriginal = GlobalKey();

      await tester.pumpWidget(montar(
        controller: controller,
        claveOriginal: claveOriginal,
      ));
      await tester.pump();

      // Act
      controller.jumpTo(1500);
      await tester.pump();

      // Assert
      expect(find.byKey(const ValueKey('filtros_flotantes_fijos')), findsOneWidget);
      expect(find.text('PANEL'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('desaparece al subir', (tester) async {
      // Arrange
      usarTamano(tester, const Size(1440, 900));
      final controller = ScrollController();
      addTearDown(controller.dispose);
      final claveOriginal = GlobalKey();

      await tester.pumpWidget(montar(
        controller: controller,
        claveOriginal: claveOriginal,
      ));
      await tester.pump();

      // Act
      controller.jumpTo(1500);
      await tester.pump();
      controller.jumpTo(0);
      await tester.pump();

      // Assert
      expect(find.byKey(const ValueKey('filtros_flotantes_fijos')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('estrecho: resumen compacto', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      final controller = ScrollController();
      addTearDown(controller.dispose);
      final claveOriginal = GlobalKey();

      await tester.pumpWidget(montar(
        controller: controller,
        claveOriginal: claveOriginal,
        filtrosActivos: 2,
      ));
      await tester.pump();

      // Act
      controller.jumpTo(1500);
      await tester.pump();

      // Assert
      expect(find.text('Filtros activos: 2'), findsOneWidget);
      expect(find.text('PANEL'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('estrecho: desplegar y limpiar', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      final controller = ScrollController();
      addTearDown(controller.dispose);
      final claveOriginal = GlobalKey();
      int vecesLimpiar = 0;

      await tester.pumpWidget(montar(
        controller: controller,
        claveOriginal: claveOriginal,
        filtrosActivos: 2,
        onLimpiar: () => vecesLimpiar++,
      ));
      await tester.pump();

      // Act
      controller.jumpTo(1500);
      await tester.pump();
      await tester.tap(find.text('Filtros activos: 2'));
      await tester.pump();

      // Assert
      expect(find.text('PANEL'), findsNWidgets(2));

      // Act
      await tester.tap(find.text('Limpiar'));
      await tester.pump();

      // Assert
      expect(vecesLimpiar, equals(1));

      // Act
      await tester.pumpWidget(montar(
        controller: controller,
        claveOriginal: claveOriginal,
        filtrosActivos: 0,
        onLimpiar: () => vecesLimpiar++,
      ));
      await tester.pump();

      // Assert
      expect(find.text('Sin filtros'), findsOneWidget);
      expect(find.text('Limpiar'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
