// test/features/maquinaria/aviso_hallazgos_dialog_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/aviso_hallazgos_dialog.dart';

void main() {
  group('preguntarGenerarRequerimiento', () {
    testWidgets('preguntarGenerarRequerimiento: acepta', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      late Future<bool> resultado;
      await tester.pumpWidget(_montar((context) {
        resultado = preguntarGenerarRequerimiento(context, hallazgos: 2);
      }));
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.byKey(const Key('aviso_generar')));
      await tester.pumpAndSettle();

      // Assert
      expect(await resultado, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('preguntarGenerarRequerimiento: rechaza', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      late Future<bool> resultado;
      await tester.pumpWidget(_montar((context) {
        resultado = preguntarGenerarRequerimiento(context, hallazgos: 3);
      }));
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      // Con el diálogo abierto: el texto muestra el número de hallazgos.
      expect(find.textContaining('Se encontraron 3 hallazgos'), findsOneWidget);

      // Act
      await tester.tap(find.text('Ahora no'));
      await tester.pumpAndSettle();

      // Assert
      expect(await resultado, isFalse);
      expect(tester.takeException(), isNull);
    });
  });
}

// ------------------------------------------------------------------ Helpers

/// Tamaño fijo del test (móvil 360x800) y reset al terminar.
void usarTamano(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Pantalla con un botón "Abrir" que llama a [alAbrir] con su contexto (el diálogo lo necesita).
Widget _montar(void Function(BuildContext context) alAbrir) => MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => alAbrir(context),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
