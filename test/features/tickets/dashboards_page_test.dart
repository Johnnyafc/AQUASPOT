// test/features/tickets/dashboards_page_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/pages/dashboard_mantenimiento_page.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/pages/dashboard_ventas_page.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/pages/dashboards_page.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/widgets/dashboard_comun_widgets.dart';

void main() {
  for (final ancho in [360.0, 1280.0]) {
    testWidgets('sin datos: avisa y no inventa ceros ($ancho px)', (tester) async {
      tester.view.physicalSize = Size(ancho, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final pagina in [const DashboardMantenimientoPage(tickets: []), const DashboardVentasPage(tickets: [])]) {
        await tester.pumpWidget(MaterialApp(home: pagina));
        expect(find.text('Sin datos en este periodo.'), findsWidgets);
        expect(find.textContaining('—'), findsWidgets);
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('selector: marca el actual y avisa el elegido', (tester) async {
    TipoDashboard? elegido;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(appBar: SelectorDashboard(actual: TipoDashboard.reparaciones, onElegir: (t) => elegido = t)),
    ));
    await tester.tap(find.text('Reparaciones'));
    expect(elegido, isNull);
    await tester.tap(find.text('Venta de repuestos'));
    expect(elegido, TipoDashboard.ventas);
  });

  test('FormatoDash: sin dato, casi cero y coma decimal', () {
    expect([FormatoDash.dias(null), FormatoDash.dias(0.01), FormatoDash.dias(0), FormatoDash.dias(3.25)], ['—', '< 0,1', '0,0', '3,3']);
    expect([FormatoDash.cantidad(null), FormatoDash.cantidad(2), FormatoDash.cantidad(2.5)], ['—', '2', '2,5']);
    expect(FormatoDash.porcentaje(null), '—');
  });
}
