// test/features/reportes/reporte_semanal_widgets_regresion_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/reportes/domain/entities/filtro_tabla_entity.dart';
import 'package:aquaspot_postventa/features/reportes/domain/entities/reporte_semanal_entity.dart';
import 'package:aquaspot_postventa/features/reportes/presentation/widgets/encabezado_filtrable_widget.dart';
import 'package:aquaspot_postventa/features/reportes/presentation/widgets/resumen_filtros_tabla_widget.dart';
import 'package:aquaspot_postventa/features/reportes/presentation/widgets/tabla_detalle_reporte_widget.dart';
import 'package:aquaspot_postventa/features/reportes/presentation/widgets/tabla_pendientes_facturar_widget.dart';
import 'package:aquaspot_postventa/features/reportes/presentation/widgets/tabla_por_equipo_reporte_widget.dart';

void main() {
  void usarTamano(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  final porEquipoPrueba = {
    TipoEquipo.Cosechadora: const ResumenReporte(
      entraron: 5,
      conProforma: 4,
      conOv: 3,
      facturados: 2,
      montoOv: 1000.0,
      montoFacturado: 800.0,
      porFacturar: 200.0,
      diferencia: 0.0,
    ),
  };

  const totalPrueba = ResumenReporte(
    entraron: 5,
    conProforma: 4,
    conOv: 3,
    facturados: 2,
    montoOv: 1000.0,
    montoFacturado: 800.0,
    porFacturar: 200.0,
    diferencia: 0.0,
  );

  final detallePrueba = [
    const FilaReporteSemanal(
      ticketId: 'T-101',
      equipo: TipoEquipo.Cosechadora,
      clienteId: 'C-1',
      estadoActual: EstadoTicket.finalizado,
      estado: EstadoFacturacion.facturado,
    ),
  ];

  final pendientesPrueba = [
    const PendienteFacturar(
      ticketId: 'T-102',
      equipo: TipoEquipo.Cosechadora,
      clienteId: 'C-2',
      estadoActual: EstadoTicket.creado,
      ovNumeros: ['OV-001'],
      ovSubtotal: 500.0,
    ),
  ];

  group('ReporteSemanalWidgetsRegresion', () {
    testWidgets('Tablas con scroll horizontal', (tester) async {
      // Arrange
      usarTamano(tester, const Size(320, 800));

      // Act
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  TablaPorEquipoReporteWidget(
                    porEquipo: porEquipoPrueba,
                    total: totalPrueba,
                  ),
                  TablaDetalleReporteWidget(
                    detalle: detallePrueba,
                    filtroPastel: null,
                    resolverCliente: (id) => 'Cliente $id',
                    onQuitarFiltroPastel: () {},
                  ),
                  TablaPendientesFacturarWidget(
                    pendientes: pendientesPrueba,
                    totalMonto: 500.0,
                    resolverCliente: (id) => 'Cliente $id',
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // Assert
      final scrollsHorizontales = find.byWidgetPredicate(
        (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
      );
      expect(scrollsHorizontales, findsNWidgets(3));
      expect(tester.takeException(), isNull);
    });

    testWidgets('T8: TablaPorEquipoReporteWidget ya no muestra "Diferencia"', (tester) async {
      // Arrange
      usarTamano(tester, const Size(900, 800));

      // Act
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TablaPorEquipoReporteWidget(
              porEquipo: porEquipoPrueba,
              total: totalPrueba,
            ),
          ),
        ),
      );

      // Assert
      expect(find.text('Diferencia'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('T9: TablaPendientesFacturarWidget muestra columna "Entrada"', (tester) async {
      // Arrange
      usarTamano(tester, const Size(900, 800));
      final pendientesConEntrada = [
        const PendienteFacturar(
          ticketId: 'T-102',
          equipo: TipoEquipo.Cosechadora,
          clienteId: 'C-2',
          estadoActual: EstadoTicket.creado,
          ovNumeros: ['OV-001'],
          ovSubtotal: 500.0,
          fechaEntrada: null,
        ),
      ];

      // Act
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TablaPendientesFacturarWidget(
              pendientes: pendientesConEntrada,
              totalMonto: 500.0,
              resolverCliente: (id) => 'Cliente $id',
            ),
          ),
        ),
      );

      // Assert
      expect(find.text('Entrada'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ResumenFiltrosTablaWidget: contador', (tester) async {
      // Arrange
      usarTamano(tester, const Size(900, 800));
      final control = ControlFiltrosTabla<String>(
        columnas: const [],
        estado: const EstadoFiltrosTabla(
          filtros: {
            'col': FiltroColumna(valores: {'X'}),
          },
        ),
        total: 3,
        visibles: 1,
        valoresDe: (_) => [],
        onFiltro: (_, __) {},
        onOrden: (_, __) {},
        onQuitarTodos: () {},
      );

      // Act
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ResumenFiltrosTablaWidget<String>(
              control: control,
            ),
          ),
        ),
      );

      // Assert
      expect(find.text('Mostrando 1 de 3'), findsOneWidget);
      expect(find.text('Quitar todos'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
