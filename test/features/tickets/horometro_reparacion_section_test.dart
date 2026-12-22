// test/features/tickets/horometro_reparacion_section_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/core/enum/marca_equipo.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/widgets/sections/confirmacion_equipo_section.dart';

void main() {
  Widget buildWidget({
    required TipoEquipo? selectedEquipo,
    required TipoRequerimiento tipoRequerimiento,
    required TextEditingController horometroController,
    GlobalKey<FormState>? formKey,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: ConfirmacionEquipoSection(
              selectedEquipo: selectedEquipo,
              tipoRequerimiento: tipoRequerimiento,
              horometroController: horometroController,
              serieController: TextEditingController(),
              fallaController: TextEditingController(),
              customEquipoController: TextEditingController(),
              accesoriosSeleccionados: const {},
              mostrarAccesorios: false,
              selectedMarca: MarcaEquipo.aquaspot,
              onEquipoChanged: (_) {},
              onAccesorioChanged: (_, _) {},
              onMarcaChanged: (_) {},
              onAddMedia: () {},
              archivosGarantia: const [],
              onRemoveArchivo: (_) {},
            ),
          ),
        ),
      ),
    );
  }

  group('ConfirmacionEquipoSection - Horómetro en Reparación', () {
    testWidgets('Reparación + Cosechadora -> aparece "Lectura del Horómetro (opcional)"', (tester) async {
      tester.view.physicalSize = const Size(600, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ctrl = TextEditingController();
      await tester.pumpWidget(buildWidget(
        selectedEquipo: TipoEquipo.Cosechadora,
        tipoRequerimiento: TipoRequerimiento.reparacion,
        horometroController: ctrl,
      ));

      expect(find.text('Lectura del Horómetro (opcional)'), findsOneWidget);
      expect(find.text('ESTO ES GARANTÍA: COSECHADORA'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Reparación + BombaTransferencia -> aparece "Lectura del Horómetro (opcional)"', (tester) async {
      final ctrl = TextEditingController();
      await tester.pumpWidget(buildWidget(
        selectedEquipo: TipoEquipo.BombaTransferencia,
        tipoRequerimiento: TipoRequerimiento.reparacion,
        horometroController: ctrl,
      ));

      expect(find.text('Lectura del Horómetro (opcional)'), findsOneWidget);
      expect(find.text('ESTO ES GARANTÍA: COSECHADORA'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Reparación + Caracol / Contador / Otros / null -> NO aparece campo de horómetro', (tester) async {
      final ctrl = TextEditingController();
      for (final eq in [TipoEquipo.Caracol, TipoEquipo.Contador, TipoEquipo.Otros, null]) {
        await tester.pumpWidget(buildWidget(
          selectedEquipo: eq,
          tipoRequerimiento: TipoRequerimiento.reparacion,
          horometroController: ctrl,
        ));

        expect(find.text('Lectura del Horómetro (opcional)'), findsNothing, reason: 'Equipo: $eq');
        expect(find.text('Lectura del Horómetro'), findsNothing, reason: 'Equipo: $eq');
      }
    });

    testWidgets('Garantía + Cosechadora -> aparece campo de garantía y NO el "(opcional)" (sin duplicación)', (tester) async {
      final ctrl = TextEditingController();
      await tester.pumpWidget(buildWidget(
        selectedEquipo: TipoEquipo.Cosechadora,
        tipoRequerimiento: TipoRequerimiento.reclamoGarantia,
        horometroController: ctrl,
      ));

      expect(find.text('ESTO ES GARANTÍA: COSECHADORA'), findsOneWidget);
      expect(find.text('Lectura del Horómetro'), findsOneWidget);
      expect(find.text('Lectura del Horómetro (opcional)'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Validación: campo horómetro opcional en reparación valida números correctamente', (tester) async {
      final ctrl = TextEditingController();

      await tester.pumpWidget(buildWidget(
        selectedEquipo: TipoEquipo.Cosechadora,
        tipoRequerimiento: TipoRequerimiento.reparacion,
        horometroController: ctrl,
      ));

      final inputFinder = find.widgetWithText(TextFormField, 'Lectura del Horómetro (opcional)');
      expect(inputFinder, findsOneWidget);
      final formField = tester.widget<TextFormField>(inputFinder);

      // 1. Vacío -> válido (opcional)
      expect(formField.validator?.call(''), isNull);
      expect(formField.validator?.call('   '), isNull);
      expect(formField.validator?.call(null), isNull);

      // 2. Número decimal válido con punto -> válido
      expect(formField.validator?.call('1250.5'), isNull);
      expect(formField.validator?.call('0'), isNull);

      // 3. Texto alfanumérico -> inválido
      expect(formField.validator?.call('abc'), 'Ingrese un número válido');

      // 4. Número con coma -> inválido (creacion_ticket_page usa double.tryParse)
      expect(formField.validator?.call('1250,5'), 'Ingrese un número válido');

      // 5. Número negativo -> inválido
      expect(formField.validator?.call('-3'), 'Ingrese un número válido');
    });
  });
}
