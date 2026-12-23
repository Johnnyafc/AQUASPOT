// test/features/reportes/barra_filtros_reporte_widget_test.dart
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/segmento_operativo.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/cliente_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/ticket_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/obtener_clientes_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/obtener_tickets_usecase.dart';
import 'package:aquaspot_postventa/features/reportes/domain/entities/facturacion_ticket_entity.dart';
import 'package:aquaspot_postventa/features/reportes/domain/entities/reporte_semanal_entity.dart';
import 'package:aquaspot_postventa/features/reportes/domain/repositories/facturacion_repository.dart';
import 'package:aquaspot_postventa/features/reportes/domain/usecases/obtener_facturacion_usecase.dart';
import 'package:aquaspot_postventa/features/reportes/presentation/bloc/reporte_semanal_cubit.dart';
import 'package:aquaspot_postventa/features/reportes/presentation/bloc/reporte_semanal_state.dart';
import 'package:aquaspot_postventa/features/reportes/presentation/widgets/barra_filtros_reporte_widget.dart';

void main() {
  Widget montar({
    required FiltroReporte filtro,
    required ReporteSemanalResultado resultado,
    String usuario = 'Administrador',
  }) {
    return MaterialApp(
      home: Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: BarraFiltrosReporteDelegate(
                filtro: filtro,
                resultado: resultado,
                usuario: usuario,
              ),
            ),
          ],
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

  final filtroDefecto = FiltroReporte(
    desde: DateTime(2026, 11, 2),
    hasta: DateTime(2026, 11, 8),
  );

  const resultadoDefecto = ReporteSemanalResultado(
    filas: [],
    detalle: [],
    resumen: ResumenReporte.vacio(),
    porEquipo: {},
    pasteles: [],
    pendientes: [],
  );

  group('BarraFiltrosReporteWidget', () {
    testWidgets('Row de fechas con scroll horizontal en pantalla angosta', (tester) async {
      // Arrange
      usarTamano(tester, const Size(320, 800));

      // Act
      await tester.pumpWidget(
        montar(
          filtro: filtroDefecto,
          resultado: resultadoDefecto,
        ),
      );

      // Assert
      expect(find.byType(SingleChildScrollView), findsAtLeastNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Botón PDF siempre visible', (tester) async {
      // Arrange
      usarTamano(tester, const Size(320, 800));

      // Act
      await tester.pumpWidget(
        montar(
          filtro: filtroDefecto,
          resultado: resultadoDefecto,
        ),
      );

      // Assert
      expect(find.byIcon(Icons.download), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Las barras de desplazamiento son visibles (thumbVisibility)', (tester) async {
      // Arrange
      usarTamano(tester, const Size(320, 800));

      // Act
      await tester.pumpWidget(
        montar(
          filtro: filtroDefecto,
          resultado: resultadoDefecto,
        ),
      );

      // Assert: una barra (Scrollbar) por cada fila desplazable (fechas/atajos,
      // equipos, tipo de requerimiento, sede y marca).
      final scrollbars = tester.widgetList<Scrollbar>(find.byType(Scrollbar)).toList();
      expect(scrollbars.length, 5);
      for (final s in scrollbars) {
        expect(s.thumbVisibility, isTrue);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('Los controles completos se mantienen sin importar el shrinkOffset', (tester) async {
      // Arrange: la barra ya no tiene un estado "compacto" de solo texto; con
      // minExtent == maxExtent, cualquier shrinkOffset debe mostrar el mismo
      // contenido completo (fechas, atajos y chips de equipo), siempre flotando.
      usarTamano(tester, const Size(1440, 900));
      final delegate = BarraFiltrosReporteDelegate(
        filtro: filtroDefecto,
        resultado: resultadoDefecto,
        usuario: 'Administrador',
      );

      // Act: shrinkOffset en 0 (tope) y en un valor alto (fondo del scroll).
      for (final shrinkOffset in [0.0, delegate.maxExtent]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => delegate.build(context, shrinkOffset, false),
              ),
            ),
          ),
        );

        // Assert
        expect(find.text('Semana anterior'), findsOneWidget);
        expect(find.text('Esta semana'), findsOneWidget);
        expect(find.byType(FilterChip), findsWidgets);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('T10: chips de Tipo/Sede/Marca visibles, Sede sin "Ninguna", y tocar un chip cambia el filtro',
        (tester) async {
      // Arrange
      usarTamano(tester, const Size(1440, 900));
      final repoFact = _FakeFacturacionRepository();
      repoFact.respuesta = const Right([]);
      final repoTicket = _FakeTicketRepository();
      final cubit = ReporteSemanalCubit(
        obtenerTickets: ObtenerTicketsUseCase(repoTicket),
        obtenerClientes: ObtenerClientesUseCase(repoTicket),
        obtenerFacturacion: ObtenerFacturacionUseCase(repoFact),
      );
      await cubit.iniciar(DateTime(2026, 11, 12));

      // Act
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider<ReporteSemanalCubit>.value(
              value: cubit,
              child: BlocBuilder<ReporteSemanalCubit, ReporteSemanalState>(
                builder: (context, state) {
                  final listo = state as ReporteSemanalListo;
                  return CustomScrollView(
                    slivers: [
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: BarraFiltrosReporteDelegate(
                          filtro: listo.filtro,
                          resultado: listo.resultado,
                          usuario: 'Administrador',
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );

      // Assert: chips de tipo y marca presentes, sede solo Durán/El Guabo (sin "Ninguna")
      expect(find.text('Reclamo de garantía'), findsOneWidget);
      expect(find.text('Reparación regular'), findsOneWidget);
      expect(find.text('Venta de repuesto'), findsOneWidget);
      expect(find.text('Durán'), findsOneWidget);
      expect(find.text('El Guabo'), findsOneWidget);
      expect(find.text('Ninguna'), findsNothing);
      expect(find.text('SEINMEX'), findsOneWidget);

      // Act: tocar el chip "Durán"
      await tester.tap(find.text('Durán'));
      await tester.pumpAndSettle();

      // Assert: el cubit refleja el nuevo filtro de sede
      final estado = cubit.state as ReporteSemanalListo;
      expect(estado.filtro.sedes, equals({Sede.DURAN}));
      expect(tester.takeException(), isNull);

      await cubit.close();
    });
  });
}

class _F {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeTicketRepository extends _F implements ITicketRepository {
  Either<Failure, List<TicketEntity>> respuestaTickets = const Right([]);
  Either<Failure, List<ClienteEntity>> respuestaClientes = const Right([]);

  @override
  Future<Either<Failure, List<TicketEntity>>> obtenerTickets(SegmentoOperativo segmento) async {
    return respuestaTickets;
  }

  @override
  Future<Either<Failure, List<ClienteEntity>>> obtenerClientes() async {
    return respuestaClientes;
  }
}

class _FakeFacturacionRepository extends _F implements FacturacionRepository {
  Either<Failure, List<FacturacionTicketEntity>> respuesta = const Right([]);

  @override
  Future<Either<Failure, List<FacturacionTicketEntity>>> obtenerTodos() async {
    return respuesta;
  }
}
