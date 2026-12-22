// test/features/reportes/reporte_semanal_cubit_test.dart
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/marca_equipo.dart';
import 'package:aquaspot_postventa/core/enum/segmento_operativo.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/cliente_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/ticket_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/obtener_clientes_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/obtener_tickets_usecase.dart';
import 'package:aquaspot_postventa/features/reportes/domain/entities/facturacion_ticket_entity.dart';
import 'package:aquaspot_postventa/features/reportes/domain/entities/filtro_tabla_entity.dart';
import 'package:aquaspot_postventa/features/reportes/domain/entities/reporte_semanal_entity.dart';
import 'package:aquaspot_postventa/features/reportes/domain/repositories/facturacion_repository.dart';
import 'package:aquaspot_postventa/features/reportes/domain/usecases/obtener_facturacion_usecase.dart';
import 'package:aquaspot_postventa/features/reportes/presentation/bloc/reporte_semanal_cubit.dart';
import 'package:aquaspot_postventa/features/reportes/presentation/bloc/reporte_semanal_state.dart';

void main() {
  group('ReporteSemanalCubit', () {
    group('iniciar', () {
      test('iniciar: carga', () async {
        // Arrange
        final repoFact = _FakeFacturacionRepository();
        repoFact.respuesta = const Right([
          FacturacionTicketEntity(
            ticketId: 'REQ-00001',
            ovNumeros: ['OV-001'],
            estado: EstadoFacturacion.facturado,
          ),
        ]);
        final repoTicket = _FakeTicketRepository();
        final cubit = ReporteSemanalCubit(
          obtenerTickets: ObtenerTicketsUseCase(repoTicket),
          obtenerClientes: ObtenerClientesUseCase(repoTicket),
          obtenerFacturacion: ObtenerFacturacionUseCase(repoFact),
        );
        final hoy = DateTime(2026, 11, 12);

        // Act
        await cubit.iniciar(hoy);

        // Assert
        expect(cubit.state, isA<ReporteSemanalListo>());
        expect(repoFact.llamadas, equals(1));

        await cubit.close();
      });

      test('iniciar: con ticketsPrecargados NO vacíos, no relee la colección tickets', () async {
        // Arrange
        final repoFact = _FakeFacturacionRepository();
        repoFact.respuesta = const Right([]);
        final repoTicket = _FakeTicketRepository();
        final cubit = ReporteSemanalCubit(
          obtenerTickets: ObtenerTicketsUseCase(repoTicket),
          obtenerClientes: ObtenerClientesUseCase(repoTicket),
          obtenerFacturacion: ObtenerFacturacionUseCase(repoFact),
        );
        final hoy = DateTime(2026, 11, 12);
        final ticketsCache = [_ticketMinimo('REQ-00001')];

        // Act
        await cubit.iniciar(hoy, ticketsPrecargados: ticketsCache);

        // Assert: se usó la caché; ObtenerTicketsUseCase nunca se llamó.
        expect(cubit.state, isA<ReporteSemanalListo>());
        expect(repoTicket.llamadasTickets, equals(0));
        expect(repoFact.llamadas, equals(1));

        await cubit.close();
      });

      test('iniciar: con ticketsPrecargados vacíos, sí relee la colección tickets', () async {
        // Arrange
        final repoFact = _FakeFacturacionRepository();
        repoFact.respuesta = const Right([]);
        final repoTicket = _FakeTicketRepository();
        final cubit = ReporteSemanalCubit(
          obtenerTickets: ObtenerTicketsUseCase(repoTicket),
          obtenerClientes: ObtenerClientesUseCase(repoTicket),
          obtenerFacturacion: ObtenerFacturacionUseCase(repoFact),
        );
        final hoy = DateTime(2026, 11, 12);

        // Act
        await cubit.iniciar(hoy, ticketsPrecargados: const []);

        // Assert: una lista vacía no cuenta como "ya cargada", así que relee.
        expect(cubit.state, isA<ReporteSemanalListo>());
        expect(repoTicket.llamadasTickets, equals(1));

        await cubit.close();
      });

      test('iniciar: error', () async {
        // Arrange
        final repoFact = _FakeFacturacionRepository();
        repoFact.respuesta = const Left(ServerFailure('error de red'));
        final repoTicket = _FakeTicketRepository();
        final cubit = ReporteSemanalCubit(
          obtenerTickets: ObtenerTicketsUseCase(repoTicket),
          obtenerClientes: ObtenerClientesUseCase(repoTicket),
          obtenerFacturacion: ObtenerFacturacionUseCase(repoFact),
        );
        final hoy = DateTime(2026, 11, 12);

        // Act
        await cubit.iniciar(hoy);

        // Assert
        expect(cubit.state, isA<ReporteSemanalError>());
        final estado = cubit.state as ReporteSemanalError;
        expect(estado.mensaje, contains('No se pudo cargar el reporte'));

        await cubit.close();
      });
    });

    group('cambiarEquipos / tocarPastel', () {
      test('cambiarEquipos / tocarPastel: no relee', () async {
        // Arrange
        final repoFact = _FakeFacturacionRepository();
        repoFact.respuesta = const Right([]);
        final repoTicket = _FakeTicketRepository();
        final cubit = ReporteSemanalCubit(
          obtenerTickets: ObtenerTicketsUseCase(repoTicket),
          obtenerClientes: ObtenerClientesUseCase(repoTicket),
          obtenerFacturacion: ObtenerFacturacionUseCase(repoFact),
        );
        final hoy = DateTime(2026, 11, 12);
        await cubit.iniciar(hoy);

        // Act
        cubit.cambiarEquipos({TipoEquipo.Caracol});
        cubit.tocarPastel(TipoEquipo.Caracol, EstadoFacturacion.conOvSinFacturar);
        cubit.tocarPastel(TipoEquipo.Caracol, EstadoFacturacion.conOvSinFacturar);

        // Assert
        expect(cubit.state, isA<ReporteSemanalListo>());
        final estado = cubit.state as ReporteSemanalListo;
        expect(estado.filtro.filtroPastel, isNull);
        expect(repoFact.llamadas, equals(1));

        await cubit.close();
      });

      test('T7: cambiarTipos / cambiarSedes / cambiarMarcas actualizan el filtro y recalculan', () async {
        // Arrange
        final repoFact = _FakeFacturacionRepository();
        repoFact.respuesta = const Right([]);
        final repoTicket = _FakeTicketRepository();
        final cubit = ReporteSemanalCubit(
          obtenerTickets: ObtenerTicketsUseCase(repoTicket),
          obtenerClientes: ObtenerClientesUseCase(repoTicket),
          obtenerFacturacion: ObtenerFacturacionUseCase(repoFact),
        );
        final hoy = DateTime(2026, 11, 12);
        await cubit.iniciar(hoy);

        // Act
        cubit.cambiarTipos({TipoRequerimiento.reparacion});
        cubit.cambiarSedes({Sede.DURAN});
        cubit.cambiarMarcas({MarcaEquipo.aquaspot});

        // Assert
        expect(cubit.state, isA<ReporteSemanalListo>());
        final estado = cubit.state as ReporteSemanalListo;
        expect(estado.filtro.tiposRequerimiento, equals({TipoRequerimiento.reparacion}));
        expect(estado.filtro.sedes, equals({Sede.DURAN}));
        expect(estado.filtro.marcas, equals({MarcaEquipo.aquaspot}));

        await cubit.close();
      });
    });

    group('filtros por columna (Detalle y Pendientes)', () {
      test('filtrarColumna: solo visibles', () async {
        // Arrange
        final repoFact = _FakeFacturacionRepository();
        repoFact.respuesta = const Right([]);
        final repoTicket = _FakeTicketRepository();
        final cubit = ReporteSemanalCubit(
          obtenerTickets: ObtenerTicketsUseCase(repoTicket),
          obtenerClientes: ObtenerClientesUseCase(repoTicket),
          obtenerFacturacion: ObtenerFacturacionUseCase(repoFact),
        );
        final hoy = DateTime(2026, 11, 12);
        await cubit.iniciar(hoy);

        // Act
        cubit.filtrarColumna(
          TablaReporte.detalle,
          'equipo',
          const FiltroColumna(valores: {'Caracol'}),
        );

        // Assert
        expect(cubit.state, isA<ReporteSemanalListo>());
        final estado = cubit.state as ReporteSemanalListo;
        expect(estado.detalleVisible, isNotNull);
        expect(estado.resultado.detalle, isNotNull);
        expect(estado.resultado.porEquipo, isNotNull);
        expect(estado.resultado.pasteles, isNotNull);

        await cubit.close();
      });

      test('filtrarColumna + cambiarEquipos: persistencia', () async {
        // Arrange
        final repoFact = _FakeFacturacionRepository();
        repoFact.respuesta = const Right([]);
        final repoTicket = _FakeTicketRepository();
        final cubit = ReporteSemanalCubit(
          obtenerTickets: ObtenerTicketsUseCase(repoTicket),
          obtenerClientes: ObtenerClientesUseCase(repoTicket),
          obtenerFacturacion: ObtenerFacturacionUseCase(repoFact),
        );
        final hoy = DateTime(2026, 11, 12);
        await cubit.iniciar(hoy);

        // Act
        cubit.filtrarColumna(
          TablaReporte.detalle,
          'equipo',
          const FiltroColumna(valores: {'Caracol'}),
        );
        cubit.cambiarEquipos({TipoEquipo.Caracol});

        // Assert
        expect(cubit.state, isA<ReporteSemanalListo>());
        final estado = cubit.state as ReporteSemanalListo;
        expect(estado.filtrosDetalle.filtros['equipo']?.valores, equals({'Caracol'}));

        await cubit.close();
      });

      test('quitarFiltrosTabla: limpieza y total', () async {
        // Arrange
        final repoFact = _FakeFacturacionRepository();
        repoFact.respuesta = const Right([]);
        final repoTicket = _FakeTicketRepository();
        final cubit = ReporteSemanalCubit(
          obtenerTickets: ObtenerTicketsUseCase(repoTicket),
          obtenerClientes: ObtenerClientesUseCase(repoTicket),
          obtenerFacturacion: ObtenerFacturacionUseCase(repoFact),
        );
        final hoy = DateTime(2026, 11, 12);
        await cubit.iniciar(hoy);

        // Act
        cubit.filtrarColumna(
          TablaReporte.pendientes,
          'equipo',
          const FiltroColumna(valores: {'Caracol'}),
        );
        cubit.quitarFiltrosTabla(TablaReporte.pendientes);

        // Assert
        expect(cubit.state, isA<ReporteSemanalListo>());
        final estado = cubit.state as ReporteSemanalListo;
        expect(estado.pendientesVisibles, equals(estado.resultado.pendientes));
        expect(estado.totalPendientesVisible, equals(estado.resultado.totalPendientesMonto));

        await cubit.close();
      });
    });
  });
}

class _F {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeTicketRepository extends _F implements ITicketRepository {
  int llamadasTickets = 0;
  int llamadasClientes = 0;
  Either<Failure, List<TicketEntity>> respuestaTickets = const Right([]);
  Either<Failure, List<ClienteEntity>> respuestaClientes = const Right([]);

  @override
  Future<Either<Failure, List<TicketEntity>>> obtenerTickets(SegmentoOperativo segmento) async {
    llamadasTickets++;
    return respuestaTickets;
  }

  @override
  Future<Either<Failure, List<ClienteEntity>>> obtenerClientes() async {
    llamadasClientes++;
    return respuestaClientes;
  }
}

class _FakeFacturacionRepository extends _F implements FacturacionRepository {
  int llamadas = 0;
  Either<Failure, List<FacturacionTicketEntity>> respuesta = const Right([]);

  @override
  Future<Either<Failure, List<FacturacionTicketEntity>>> obtenerTodos() async {
    llamadas++;
    return respuesta;
  }
}

// Ticket mínimo, solo para probar que ReporteSemanalCubit.iniciar reutiliza
// una lista de tickets ya cargada en vez de leer Firestore de nuevo (los
// valores de cada campo no importan para este test).
TicketEntity _ticketMinimo(String id) {
  return TicketEntity(
    id: id,
    estadoActual: EstadoTicket.creado,
    sede: Sede.DURAN,
    clienteId: 'CLI-1',
    campamento: 'Camp',
    nombreContacto: 'Contacto',
    emailContacto: 'contacto@email.com',
    telefonoContacto: '0999999999',
    equipoDetalle: 'Detalle',
    accesoriosRecibidos: null,
    equipo: TipoEquipo.Caracol,
    fallaReportada: 'Falla',
    numeroSerie: 'SERIE',
    historialEventos: const [],
    tipoRequerimiento: TipoRequerimiento.reparacion,
    lugarAtencion: LugarAtencion.taller,
    esRegistroCompleto: true,
  );
}
