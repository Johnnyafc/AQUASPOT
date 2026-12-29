// ============================================================================
// PLANTILLA: test de sección / diálogo / widget de pantalla
// REGLAS (cumplirlas siempre; este bloque NO se copia al test):
//  1. Ruta: test/features/<feature>/<widget>_test.dart; primera línea = comentario con la ruta.
//  2. Un helper _montar(...) que envuelve el widget en MaterialApp > Scaffold > Form >
//     SingleChildScrollView, con controllers y callbacks vacíos para todo lo que no se prueba.
//  3. Tamaño fijo por test con tester.view.physicalSize + devicePixelRatio 1.0 y addTearDown
//     para resetear. Tamaños: móvil Size(360, 800) y escritorio Size(1440, 900). Si la tabla no
//     dice cuál, usar móvil.
//  4. Un testWidgets por fila. Buscar por texto visible exacto de la tabla (find.text) o por Key.
//     Para "no aparece" usar findsNothing; para "aparece una vez" findsOneWidget.
//  5. Validaciones de Form: formKey.currentState!.validate() y luego buscar el mensaje de error.
//  6. Siempre al final: expect(tester.takeException(), isNull); (cubre RenderFlex overflow).
//  7. Sin Firebase, sin Blocs reales: si el widget lee un Bloc, inyectar uno con fake (fake_repositorio.tpl).
//  8. Esperados LITERALES de la tabla. No inventar casos.
// ============================================================================

// test/features/{{feature}}/{{archivo_test}}.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/{{ruta_widget}}.dart';
{{imports_extra}}

void main() {
  Widget montar({{parametros_variables}}, GlobalKey<FormState>? formKey) {
    return MaterialApp(
      home: Scaffold(
        body: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: {{Widget}}(
              {{argumentos_del_widget}}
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

  group('{{Widget}}', () {
    // ↓ Repetir por cada fila de la tabla.
    testWidgets('{{caso}}', (tester) async {
      // Arrange
      usarTamano(tester, const Size({{ancho}}, {{alto}}));
      final formKey = GlobalKey<FormState>();
      await tester.pumpWidget(montar({{valores_del_caso}}, formKey));

      // Act
      {{accion}} // p. ej. await tester.enterText(find.byType(TextFormField).first, 'abc'); formKey.currentState!.validate(); await tester.pump();

      // Assert
      {{expect}} // p. ej. expect(find.text('Lectura del Horómetro (opcional)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
