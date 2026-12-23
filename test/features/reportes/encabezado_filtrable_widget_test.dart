// test/features/reportes/encabezado_filtrable_widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/features/reportes/domain/entities/filtro_tabla_entity.dart';
import 'package:aquaspot_postventa/features/reportes/presentation/widgets/encabezado_filtrable_widget.dart';

void main() {
  Widget montar<T>({
    required ColumnaTabla<T> columna,
    required ControlFiltrosTabla<T> control,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: EncabezadoFiltrable<T>(
          columna: columna,
          control: control,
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

  final colPrueba = ColumnaTabla<String>(
    id: 'categoria',
    titulo: 'Categoría',
    tipo: TipoColumna.categoria,
    texto: (s) => s,
  );

  group('EncabezadoFiltrable', () {
    testWidgets('abrir y aplicar', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      FiltroColumna? filtroRecibido;
      final control = ControlFiltrosTabla<String>(
        columnas: [colPrueba],
        estado: EstadoFiltrosTabla.vacio,
        total: 1,
        visibles: 1,
        valoresDe: (_) => ['Alfa', 'Beta'],
        onFiltro: (_, f) => filtroRecibido = f,
        onOrden: (_, __) {},
        onQuitarTodos: () {},
      );

      await tester.pumpWidget(montar(columna: colPrueba, control: control));

      // Act
      await tester.tap(find.byIcon(Icons.filter_alt_outlined));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Seleccionar todo'), findsOneWidget);
      await tester.tap(find.text('Alfa'));
      await tester.tap(find.text('Aplicar'));
      await tester.pumpAndSettle();
      expect(filtroRecibido, isNotNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('filtro activo', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      final control = ControlFiltrosTabla<String>(
        columnas: [colPrueba],
        estado: const EstadoFiltrosTabla(
          filtros: {
            'categoria': FiltroColumna(valores: {'Alfa'}),
          },
        ),
        total: 1,
        visibles: 1,
        valoresDe: (_) => ['Alfa'],
        onFiltro: (_, __) {},
        onOrden: (_, __) {},
        onQuitarTodos: () {},
      );

      await tester.pumpWidget(montar(columna: colPrueba, control: control));

      // Assert
      expect(find.byIcon(Icons.filter_alt), findsOneWidget);

      // Act
      await tester.tap(find.byIcon(Icons.filter_alt));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Quitar filtro'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
