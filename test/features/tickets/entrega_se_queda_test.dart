// Entrega: los anulados no salen y, al subir la guía o la factura, la pantalla
// se queda en el mismo requerimiento para subir la otra.
import 'dart:async';
import 'dart:io';

import 'package:aquaspot_postventa/core/enum/rol_usuario.dart';
import 'package:aquaspot_postventa/core/enum/segmento_operativo.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/SubirOrdenVentaUseCase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_documento_comercial_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_documento_evaluacion_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_orden_compra_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/finalizar_evaluacion_venta_repuesto_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/registrar_cotizacion_compras_venta_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/guardar_repuestos_venta_comercial_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/confirmar_aceptacion_cliente_venta_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/registrar_codigos_creados_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/cerrar_entrega_venta_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/sincronizar_reserva_stock_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/cambios_despacho_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/cambios_taller_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/crear_ticket_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/notificar_y_generar_acta_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/obtener_clientes_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/obtener_tickets_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/escuchar_tickets_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/ActualizarTicketUseCase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_evidencia_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_acta_pdf_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/generar_acta_pdf_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_check_liberacion_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/ticket_repository.dart';
import 'package:aquaspot_postventa/core/services/borrador_storage_service.dart';
import 'package:aquaspot_postventa/features/auth/domain/entities/usuario_entity.dart';
import 'package:aquaspot_postventa/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:aquaspot_postventa/features/auth/presentation/bloc/auth_state.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/bandejas_proceso_service.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/pages/bandeja_entregas_page.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/pages/formulario_entrega_page.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/ticket_bloc.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/ticket_event.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/ticket_state.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart' show PlatformFile;

class _ObtenerClientesUseCase extends Fake implements ObtenerClientesUseCase {}
class _CrearTicketUseCase extends Fake implements CrearTicketUseCase {}
class _NotificarYGenerarActaUseCase extends Fake implements NotificarYGenerarActaUseCase {}
class _SubirEvidenciaUseCase extends Fake implements SubirEvidenciaUseCase {}
class _SubirActaPdfUseCase extends Fake implements SubirActaPdfUseCase {}
class _GenerarActaPdfUseCase extends Fake implements GenerarActaPdfUseCase {}
class _SubirDocumentoEvaluacionUseCase extends Fake implements SubirDocumentoEvaluacionUseCase {
  bool falla = false;
  @override
  Future<Either<Failure, String>> call(PlatformFile archivo, String ticketId, String subcarpeta) async =>
      falla ? const Left(ServerFailure('sin red')) : Right('https://x/$subcarpeta/${archivo.name}');
}
class _SubirDocumentoComercialUseCase extends Fake implements SubirDocumentoComercialUseCase {}
class _SubirOrdenVentaUseCase extends Fake implements SubirOrdenVentaUseCase {}
class _SubirOrdenCompraUseCase extends Fake implements SubirOrdenCompraUseCase {}
class _FinalizarEvaluacionVentaRepuestoUseCase extends Fake implements FinalizarEvaluacionVentaRepuestoUseCase {}
class _RegistrarCotizacionComprasVentaUseCase extends Fake implements RegistrarCotizacionComprasVentaUseCase {}
class _GuardarRepuestosVentaComercialUseCase extends Fake implements GuardarRepuestosVentaComercialUseCase {}
class _ConfirmarAceptacionClienteVentaUseCase extends Fake implements ConfirmarAceptacionClienteVentaUseCase {}
class _RegistrarCodigosCreadosUseCase extends Fake implements RegistrarCodigosCreadosUseCase {}
class _CerrarEntregaVentaUseCase extends Fake implements CerrarEntregaVentaUseCase {}
class _SubirCheckLiberacionUseCase extends Fake implements SubirCheckLiberacionUseCase {}
class _SincronizarReservaStockUseCase extends Fake implements SincronizarReservaStockUseCase {
  @override
  Future<Either<Failure, void>> call(TicketEntity ticket) async => const Right(null);
}

class _Auth extends Fake implements AuthBloc {
  @override
  AuthState get state => const Authenticated(UsuarioEntity(uid: 'u', nombre: 'Ana', email: 'a@x', rol: RolUsuario.comercial, segmento: SegmentoOperativo.ninguno));
  @override
  Stream<AuthState> get stream => const Stream.empty();
  @override
  Future<void> close() async {}
}

class _Repo extends Fake implements ITicketRepository {
  final vivo = StreamController<Either<Failure, List<TicketEntity>>>();
  final escritos = <TicketEntity>[];
  List<TicketEntity> lista = const [];
  int lecturas = 0;

  @override
  Stream<Either<Failure, List<TicketEntity>>> escucharTickets() => vivo.stream;
  @override
  Future<Either<Failure, List<TicketEntity>>> obtenerTickets(SegmentoOperativo segmento) async {
    lecturas++;
    return Right(lista);
  }

  @override
  Future<Either<Failure, TicketEntity>> actualizarTicket(TicketEntity ticket) async {
    escritos.add(ticket);
    return Right(ticket);
  }
}

TicketBloc _bloc(_Repo repo, _SubirDocumentoEvaluacionUseCase subir) => TicketBloc(
      obtenerClientes: _ObtenerClientesUseCase(),
      crearTicket: _CrearTicketUseCase(),
      notificarYGenerarActa: _NotificarYGenerarActaUseCase(),
      obtenerTickets: ObtenerTicketsUseCase(repo),
      escucharTickets: EscucharTicketsUseCase(repo),
      actualizarTicket: ActualizarTicketUseCase(repo),
      subirEvidenciaUseCase: _SubirEvidenciaUseCase(),
      subirActaPdfUseCase: _SubirActaPdfUseCase(),
      generarActaPdfUseCase: _GenerarActaPdfUseCase(),
      notificarYGenerarActaUseCase: _NotificarYGenerarActaUseCase(),
      subirDocumentoEvaluacionUseCase: subir,
      subirDocumentoComercialUseCase: _SubirDocumentoComercialUseCase(),
      subirOrdenVentaUseCase: _SubirOrdenVentaUseCase(),
      subirOrdenCompraUseCase: _SubirOrdenCompraUseCase(),
      finalizarEvaluacionVentaRepuesto: _FinalizarEvaluacionVentaRepuestoUseCase(),
      registrarCotizacionComprasVenta: _RegistrarCotizacionComprasVentaUseCase(),
      guardarRepuestosVentaComercial: _GuardarRepuestosVentaComercialUseCase(),
      confirmarAceptacionClienteVenta: _ConfirmarAceptacionClienteVentaUseCase(),
      registrarCodigosCreados: _RegistrarCodigosCreadosUseCase(),
      cerrarEntregaVenta: _CerrarEntregaVentaUseCase(),
      subirCheckLiberacion: _SubirCheckLiberacionUseCase(),
      sincronizarReservaStock: _SincronizarReservaStockUseCase(),
      cambiosDespacho: CambiosDespachoUseCase(repo),
      cambiosTaller: CambiosTallerUseCase(repo),
      ticketRepository: repo,
    );

TicketEntity _t(String id, [EstadoTicket estado = EstadoTicket.comercial]) => TicketEntity(
      id: id,
      estadoActual: estado,
      sede: Sede.DURAN,
      clienteId: 'c1',
      campamento: 'x',
      nombreContacto: 'x',
      emailContacto: 'x@x.com',
      telefonoContacto: '1',
      equipoDetalle: 'x',
      accesoriosRecibidos: const {},
      equipo: TipoEquipo.Caracol,
      fallaReportada: 'x',
      numeroSerie: 'x',
      historialEventos: const [],
      tipoRequerimiento: TipoRequerimiento.reparacion,
      lugarAtencion: LugarAtencion.taller,
      esRegistroCompleto: true,
    );

void main() {
  test('Entrega muestra lo que sigue en curso; ni finalizados ni anulados', () {
    final salen = EstadoTicket.values.where((e) => BandejasProcesoService.enEntrega(_t('R', e))).toSet();
    expect(salen, EstadoTicket.values.toSet().difference({EstadoTicket.finalizado, EstadoTicket.anulado}));
    expect(BandejasProcesoService.enRecepcionBodega(_t('R', EstadoTicket.anulado)), isFalse);
    expect(BandejasProcesoService.enRecepcionBodega(_t('R', EstadoTicket.finalizado)), isTrue);
  });

  test('Las OT de mantenimiento interno no salen en Entrega en ningún estado', () {
    for (final e in EstadoTicket.values) {
      final ot = _t('OT', e).copyWith(tipoRequerimiento: TipoRequerimiento.mantenimientoInterno);
      expect(BandejasProcesoService.enEntrega(ot), isFalse, reason: e.name);
    }
    for (final tipo in TipoRequerimiento.values.where((x) => x != TipoRequerimiento.mantenimientoInterno)) {
      final t = _t('R', EstadoTicket.compras).copyWith(tipoRequerimiento: tipo);
      expect(BandejasProcesoService.enEntrega(t), isTrue, reason: tipo.name);
    }
  });

  group('pantalla de entrega', () {
    late _Repo repo;
    late _SubirDocumentoEvaluacionUseCase subir;
    late TicketBloc bloc;
    late Directory dir;

    setUp(() async {
      dir = Directory.systemTemp.createTempSync('entrega');
      for (final n in ['guia.pdf', 'factura.pdf']) {
        File('${dir.path}/$n').writeAsBytesSync([1, 2, 3]);
      }
      SharedPreferences.setMockInitialValues({});
      await BorradorStorageService.guardarBorrador(clave: BorradorStorageService.claveDraftEntrega('REQ-1'), datos: {
        'observacion': 'Entregar en muelle',
        'guiaPath': '${dir.path}/guia.pdf',
        'facturaPath': '${dir.path}/factura.pdf',
      });
      repo = _Repo()..lista = [_t('REQ-1', EstadoTicket.entrega), _t('REQ-2', EstadoTicket.anulado), _t('REQ-3')];
      subir = _SubirDocumentoEvaluacionUseCase();
    });
    tearDown(() => dir.deleteSync(recursive: true));

    Future<void> abrir(WidgetTester tester) async {
      // Dentro de la prueba: el bloc debe correr con el reloj de la prueba.
      bloc = _bloc(repo, subir);
      tester.view.physicalSize = const Size(1000, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: _Auth()),
          BlocProvider<TicketBloc>.value(value: bloc),
        ],
        child: const MaterialApp(home: BandejaEntregasPage()),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Ticket: REQ-2'), findsNothing, reason: 'anulado');
      expect(find.text('Ticket: REQ-3'), findsOneWidget, reason: 'etapa anterior');
      await tester.tap(find.text('Ticket: REQ-1'));
      await tester.pumpAndSettle();
    }

    for (final (primero, segundo, falta) in [('GUÍA', 'FACTURA', 'Falta la factura'), ('FACTURA', 'GUÍA', 'Falta la guía')]) {
      testWidgets('$primero y luego $segundo sin salir del requerimiento', (tester) async {
        await abrir(tester);
        final lecturas = repo.lecturas;
        await tester.tap(find.text('SUBIR $primero'));
        await tester.pumpAndSettle();
        expect(find.byType(FormularioEntregaPage), findsOneWidget);
        expect(find.textContaining(falta), findsOneWidget);
        expect(find.text('✅ Registrado en Base de Datos'), findsOneWidget);
        expect(find.text('Entregar en muelle'), findsOneWidget);
        expect(find.text('SUBIR $primero'), findsNothing);

        await tester.tap(find.text('SUBIR $segundo'));
        await tester.pumpAndSettle();
        expect(find.byType(FormularioEntregaPage), findsOneWidget);
        expect(find.text('✅ Registrado en Base de Datos'), findsNWidgets(2));
        expect(find.textContaining('requerimiento está finalizado'), findsOneWidget);
        expect(find.text('Reemplazar'), findsNothing);

        final guardado = repo.escritos.last;
        expect(guardado.urlGuiaRemision, contains('guia.pdf'));
        expect(guardado.urlFactura, contains('factura.pdf'));
        expect(guardado.estadoActual, EstadoTicket.finalizado);
        expect(guardado.historialEventos, hasLength(2), reason: 'conserva la auditoría del primero');
        expect(repo.lecturas, lecturas, reason: 'no vuelve a leer la lista');

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Ticket: REQ-1'), findsNothing);
        expect(find.text('Ticket: REQ-3'), findsOneWidget);
      });
    }

    testWidgets('si la subida falla, se avisa y no se pierde nada', (tester) async {
      await abrir(tester);
      subir.falla = true;
      await tester.tap(find.text('SUBIR GUÍA'));
      await tester.pumpAndSettle();
      expect(find.textContaining('sin red'), findsOneWidget);
      expect(find.text('SUBIR GUÍA'), findsOneWidget);
      expect(find.text('SUBIR FACTURA'), findsOneWidget);
      expect(find.text('Entregar en muelle'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Ticket: REQ-1'), findsOneWidget, reason: 'la bandeja no queda en error');
    });

    testWidgets('si otra persona lo anula, la pantalla abierta deja de admitir documentos', (tester) async {
      await abrir(tester);
      bloc.add(const EscucharTicketsEvent(uid: 'u'));
      repo.vivo.add(Right([_t('REQ-1', EstadoTicket.anulado)]));
      await tester.pumpAndSettle();
      expect(find.textContaining('está anulado'), findsOneWidget);
      expect(find.text('SUBIR GUÍA'), findsNothing);
    });
  });
}
