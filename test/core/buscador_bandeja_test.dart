import 'package:aquaspot_postventa/core/widgets/buscador_bandeja.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget pantalla(List<String> items, {bool cargando = false}) => MaterialApp(
        home: Scaffold(
          body: cargando
              ? const CircularProgressIndicator()
              : BuscadorBandeja<String>(
                  items: items,
                  textoDe: (s) => s,
                  ayuda: 'Buscar',
                  builder: (_, v) => v.isEmpty ? const Text('Bandeja vacía') : ListView(children: [for (final s in v) Text(s)]),
                ),
        ),
      );

  testWidgets('filtra, cuenta, avisa sin resultados y limpia', (tester) async {
    await tester.pumpWidget(pantalla(['Bomba', 'Caracol', 'Camión']));
    expect(find.textContaining('encontrados'), findsNothing);
    await tester.enterText(find.byType(TextField), 'camion');
    await tester.pump();
    expect(find.text('1 de 3 encontrados'), findsOneWidget);
    expect(find.text('Camión'), findsOneWidget);
    expect(find.text('Bomba'), findsNothing);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.byType(SinResultados), findsOneWidget);
    await tester.tap(find.byTooltip('Limpiar búsqueda'));
    await tester.pump();
    expect(find.text('Bomba'), findsOneWidget);
  });

  testWidgets('conserva lo escrito con cambios en vivo, al cargar y si la lista se vacía un momento', (tester) async {
    await tester.pumpWidget(pantalla(['Bomba', 'Caracol']));
    await tester.enterText(find.byType(TextField), 'cara');
    await tester.pump();
    await tester.pumpWidget(pantalla(['Bomba', 'Caracol', 'Caracol 2']));
    expect(find.text('2 de 3 encontrados'), findsOneWidget);
    await tester.pumpWidget(pantalla([], cargando: true));
    await tester.pumpWidget(pantalla([]));
    expect(find.text('Bandeja vacía'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tester.pumpWidget(pantalla(['Bomba', 'Caracol']));
    expect(find.text('1 de 2 encontrados'), findsOneWidget);
    expect(find.text('Bomba'), findsNothing);
  });

  testWidgets('cabe en un celular angosto con el teclado abierto', (tester) async {
    tester.view.physicalSize = const Size(320, 280);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(pantalla(['Bomba']));
    await tester.enterText(find.byType(TextField), 'nada que ver');
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
