// test/features/tickets/tiempo_real_tickets_test.dart
//
// Tiempo real: un cambio hecho por otro usuario llega a todas las bandejas sin
// recargar y sin molestar a quien está llenando un formulario.
import 'dart:async';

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
import 'package:aquaspot_postventa/features/tickets/data/datasources/lista_tickets_en_vivo.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/ticket_repository.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/ticket_bloc.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/ticket_event.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/ticket_state.dart';
import 'package:dartz/dartz.dart' hide State;
// ignore: depend_on_referenced_packages, viene con flutter_test
import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _ObtenerClientesUseCase extends Fake implements ObtenerClientesUseCase {}
class _CrearTicketUseCase extends Fake implements CrearTicketUseCase {}
class _NotificarYGenerarActaUseCase extends Fake implements NotificarYGenerarActaUseCase {}
class _SubirEvidenciaUseCase extends Fake implements SubirEvidenciaUseCase {}
class _SubirActaPdfUseCase extends Fake implements SubirActaPdfUseCase {}
class _GenerarActaPdfUseCase extends Fake implements GenerarActaPdfUseCase {}
class _SubirDocumentoEvaluacionUseCase extends Fake implements SubirDocumentoEvaluacionUseCase {}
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
class _SincronizarReservaStockUseCase extends Fake implements SincronizarReservaStockUseCase {}

class _Repo extends Fake implements ITicketRepository {
  final escuchas = <StreamController<Either<Failure, List<TicketEntity>>>>[];
  int cerradas = 0;
  int lecturas = 0;
  Completer<Either<Failure, List<TicketEntity>>>? lectura;
  List<TicketEntity> guardados = const [];

  int get abiertas => escuchas.length - cerradas;
  void llega(List<TicketEntity> l) => escuchas.last.add(Right(l));
  void falla() => escuchas.last.add(const Left(ServerFailure('permiso denegado')));

  @override
  Stream<Either<Failure, List<TicketEntity>>> escucharTickets() {
    final c = StreamController<Either<Failure, List<TicketEntity>>>(onCancel: () => cerradas++);
    escuchas.add(c);
    return c.stream;
  }

  @override
  Future<Either<Failure, List<TicketEntity>>> obtenerTickets(SegmentoOperativo segmento) {
    lecturas++;
    return lectura?.future ?? Future.value(Right(guardados));
  }
}

TicketBloc _bloc(_Repo repo) => TicketBloc(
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
      subirDocumentoEvaluacionUseCase: _SubirDocumentoEvaluacionUseCase(),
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

Future<void> _esperar() => Future<void>.delayed(const Duration(milliseconds: 10));

/// Bloc al que se le puede fijar el estado, como queda tras una operación.
extension on TicketBloc {
  // ignore: invalid_use_of_visible_for_testing_member
  void poner(TicketState s) => emit(s);
}

void main() {
  group('escucha en el TicketBloc', () {
    late _Repo repo;
    late TicketBloc bloc;
    setUp(() => bloc = _bloc(repo = _Repo()));
    tearDown(() => bloc.close());

    test('el cambio de otro usuario pasa el ticket de una bandeja a otra', () async {
      bloc.add(const EscucharTicketsEvent(uid: 'u1'));
      await _esperar();
      repo.llega([_t('REQ-2'), _t('REQ-1')]);
      await _esperar();
      expect(bloc.state.status, TicketStatus.loaded);
      expect(bloc.state.ticketsComerciales.map((t) => t.id), ['REQ-2', 'REQ-1']);

      repo.llega([_t('REQ-2'), _t('REQ-1', EstadoTicket.cotizado)]);
      await _esperar();
      expect(bloc.state.ticketsComerciales.map((t) => t.id), ['REQ-2']);
      expect(bloc.state.proformasEnviadas.map((t) => t.id), ['REQ-1']);
      expect(bloc.state.tickets, bloc.state.historial);
    });

    test('no toca mensaje, ticket en edición ni una operación en curso', () async {
      bloc.add(const EscucharTicketsEvent(uid: 'u1'));
      await _esperar();
      for (final s in [TicketStatus.loading, TicketStatus.operationSuccess, TicketStatus.evidenceUploaded]) {
        final antes = bloc.state.copyWith(status: s, message: 'Guardado', currentTicket: _t('REQ-1'));
        bloc.poner(antes);
        repo.llega([_t('REQ-1', EstadoTicket.cotizado)]);
        await _esperar();
        expect(bloc.state.status, s);
        expect(bloc.state.message, 'Guardado');
        expect(bloc.state.currentTicket, _t('REQ-1'));
        expect(TicketState.esCambioPropio(antes, bloc.state), isFalse);
        expect(bloc.state.historial.single.estadoActual, EstadoTicket.cotizado);
      }
    });

    test('volver a entrar al menú no duplica la escucha', () async {
      bloc
        ..add(const EscucharTicketsEvent(uid: 'u1'))
        ..add(const EscucharTicketsEvent(uid: 'u1'));
      await _esperar();
      expect(repo.escuchas.length, 1);
    });

    test('con la escucha activa la carga manual no vuelve a leer ni muestra cargando', () async {
      bloc.add(const EscucharTicketsEvent(uid: 'u1'));
      await _esperar();
      repo.llega([_t('REQ-1')]);
      await _esperar();
      final vistos = <TicketStatus>[];
      final sub = bloc.stream.listen((s) => vistos.add(s.status));
      bloc.poner(bloc.state.copyWith(status: TicketStatus.operationSuccess));
      bloc.add(const ObtenerHistorialTicketsEvent(segmento: SegmentoOperativo.caracol));
      await _esperar();
      expect(repo.lecturas, 0);
      expect(vistos, isNot(contains(TicketStatus.loading)));
      expect(bloc.state.historial.single.id, 'REQ-1');
      await sub.cancel();
    });

    test('una carga por segmento que termina tarde no recorta la lista en vivo', () async {
      repo.lectura = Completer();
      bloc
        ..add(const EscucharTicketsEvent(uid: 'u1'))
        ..add(const ObtenerHistorialTicketsEvent(segmento: SegmentoOperativo.caracol));
      await _esperar();
      repo.llega([_t('REQ-2'), _t('REQ-1')]);
      await _esperar();
      repo.lectura!.complete(Right([_t('REQ-1')]));
      await _esperar();
      expect(bloc.state.status, TicketStatus.loaded);
      expect(bloc.state.historial.length, 2);
    });

    test('si falla conserva la lista y la carga manual sigue sirviendo', () async {
      bloc.add(const EscucharTicketsEvent(uid: 'u1'));
      await _esperar();
      repo.llega([_t('REQ-1')]);
      await _esperar();
      repo.falla();
      await _esperar();
      expect(repo.abiertas, 0);
      expect(bloc.state.status, TicketStatus.loaded);
      expect(bloc.state.historial.single.id, 'REQ-1');
      repo.guardados = [_t('REQ-3')];
      bloc.add(const ObtenerHistorialTicketsEvent(segmento: SegmentoOperativo.ninguno));
      await _esperar();
      expect(repo.lecturas, 1);
      expect(bloc.state.historial.single.id, 'REQ-3');
    });

    test('al cerrar sesión corta la escucha y vacía las listas', () async {
      bloc.add(const EscucharTicketsEvent(uid: 'u1'));
      await _esperar();
      repo.llega([_t('REQ-1')]);
      await _esperar();
      bloc.add(const DetenerEscuchaTicketsEvent());
      await _esperar();
      expect(repo.abiertas, 0);
      expect(bloc.state.historial, isEmpty);
      expect(bloc.state.tickets, isEmpty);
    });

    test('otro usuario: una escucha nueva, sin lo del anterior', () async {
      bloc.add(const EscucharTicketsEvent(uid: 'u1'));
      await _esperar();
      repo.llega([_t('REQ-1')]);
      await _esperar();
      repo.llega([_t('REQ-TARDE')]);
      bloc.add(const EscucharTicketsEvent(uid: 'u2'));
      await _esperar();
      expect((repo.escuchas.length, repo.abiertas), (2, 1));
      expect(bloc.state.historial, isEmpty);
      repo.llega([_t('REQ-9')]);
      await _esperar();
      expect(bloc.state.historial.single.id, 'REQ-9');
    });

    test('una lectura pedida por el usuario anterior no llega al nuevo', () async {
      repo.lectura = Completer();
      bloc
        ..add(const EscucharTicketsEvent(uid: 'u1'))
        ..add(const ObtenerHistorialTicketsEvent(segmento: SegmentoOperativo.ninguno));
      await _esperar();
      bloc.add(const DetenerEscuchaTicketsEvent());
      await _esperar();
      repo.lectura!.complete(Right([_t('REQ-1')]));
      await _esperar();
      expect(bloc.state.historial, isEmpty);
    });

    test('close corta la escucha', () async {
      bloc.add(const EscucharTicketsEvent(uid: 'u1'));
      await _esperar();
      await bloc.close();
      expect(repo.abiertas, 0);
    });
  });

  test('reabre sola con esperas y se rinde; la carga manual la reabre', () {
    fakeAsync((reloj) {
      final repo = _Repo();
      final bloc = _bloc(repo)..add(const EscucharTicketsEvent(uid: 'u1'));
      reloj.flushMicrotasks();
      for (final espera in TicketBloc.esperasReintento) {
        repo.falla();
        reloj.flushMicrotasks();
        final antes = repo.escuchas.length;
        reloj.elapse(espera - const Duration(seconds: 1));
        expect(repo.escuchas.length, antes);
        reloj.elapse(const Duration(seconds: 1));
        expect(repo.escuchas.length, antes + 1);
      }
      repo.falla();
      reloj.elapse(const Duration(hours: 1));
      expect((repo.escuchas.length, repo.abiertas), (4, 0));
      bloc.add(const ObtenerHistorialTicketsEvent(segmento: SegmentoOperativo.ninguno));
      reloj.flushMicrotasks();
      expect(repo.abiertas, 1);
      bloc.close();
      reloj.flushMicrotasks();
    });
  });

  testWidgets('un aviso en vivo no repite el mensaje ni borra lo escrito', (tester) async {
    final repo = _Repo();
    final bloc = _bloc(repo);
    addTearDown(bloc.close);
    var avisos = 0;
    await tester.pumpWidget(MaterialApp(
      home: BlocProvider.value(
        value: bloc,
        child: Scaffold(
          body: BlocConsumer<TicketBloc, TicketState>(
            listenWhen: TicketState.esCambioPropio,
            listener: (_, s) {
              if (s.status == TicketStatus.operationSuccess) avisos++;
            },
            builder: (_, s) => Column(children: [Text('hay ${s.historial.length}'), const TextField()]),
          ),
        ),
      ),
    ));
    bloc.add(const EscucharTicketsEvent(uid: 'u1'));
    await tester.pump();
    bloc.poner(bloc.state.copyWith(status: TicketStatus.operationSuccess));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'a medio llenar');
    repo.llega([_t('REQ-1'), _t('REQ-2')]);
    await tester.pump();
    await tester.pump();
    expect(find.text('hay 2'), findsOneWidget);
    expect(find.text('a medio llenar'), findsOneWidget);
    expect(avisos, 1);
  });

  group('ListaTicketsEnVivo', () {
    var lecturas = 0;
    DocTicketVivo doc(String id, String estado, {bool pendiente = false}) => DocTicketVivo(
          id: id,
          pendiente: pendiente,
          datos: () {
            lecturas++;
            return {'estadoActual': estado, 'tipoRequerimiento': 'reparacion', 'equipo': 'Caracol'};
          },
        );
    setUp(() => lecturas = 0);

    test('solo vuelve a leer lo que cambió, del último al primero', () {
      final l = ListaTicketsEnVivo();
      final uno = l.aplicar(docs: [doc('REQ-1', 'comercial'), doc('REQ-2', 'comercial')], cambiados: {'REQ-1', 'REQ-2'}, deCache: false)!;
      expect(uno.map((t) => t.id), ['REQ-2', 'REQ-1']);
      lecturas = 0;
      final dos = l.aplicar(docs: [doc('REQ-1', 'cotizado'), doc('REQ-2', 'comercial')], cambiados: {'REQ-1'}, deCache: false)!;
      expect(lecturas, 1);
      expect(dos.last.estadoActual, EstadoTicket.cotizado);
      expect(identical(dos.first, uno.first), isTrue);
    });

    test('no muestra una lista parcial de la caché; la completa el servidor', () {
      final l = ListaTicketsEnVivo();
      expect(l.aplicar(docs: [doc('REQ-1', 'comercial')], cambiados: {'REQ-1'}, deCache: true), isNull);
      expect(l.aplicar(docs: [doc('REQ-1', 'comercial')], cambiados: {}, deCache: false), hasLength(1));
      expect(l.aplicar(docs: [doc('REQ-1', 'comercial')], cambiados: {}, deCache: false), isNull);
    });

    test('la copia local sale al instante solo si está completa y sin cambios por enviar', () {
      final confirmados = <int>[];
      final docs = [doc('REQ-1', 'comercial'), doc('REQ-2', 'comercial')];
      const ids = {'REQ-1', 'REQ-2'};
      ListaTicketsEnVivo con(int? n) => ListaTicketsEnVivo(completosEnCopia: n, alConfirmar: confirmados.add);
      expect(con(3).aplicar(docs: docs, cambiados: ids, deCache: true), isNull, reason: 'parcial');
      expect(con(0).aplicar(docs: [], cambiados: {}, deCache: true), isNull, reason: 'vacía');
      expect(con(2).aplicar(docs: [docs.first, doc('REQ-2', 'x', pendiente: true)], cambiados: ids, deCache: true), isNull,
          reason: 'sin enviar');
      final l = con(2);
      expect(l.aplicar(docs: docs, cambiados: ids, deCache: true), hasLength(2));
      expect(confirmados, isEmpty);
      final r = l.aplicar(docs: [docs.first, doc('REQ-2', 'cotizado'), doc('REQ-3', 'comercial')], cambiados: {'REQ-2', 'REQ-3'}, deCache: false)!;
      expect(r.map((t) => t.estadoActual.name), ['comercial', 'cotizado', 'comercial']);
      expect(confirmados, [3]);
    });

    test('lo propio sin confirmar espera; al confirmarse se lee', () {
      final l = ListaTicketsEnVivo()..aplicar(docs: [doc('REQ-1', 'comercial')], cambiados: {'REQ-1'}, deCache: false);
      expect(l.aplicar(docs: [doc('REQ-1', 'cotizado', pendiente: true)], cambiados: {'REQ-1'}, deCache: false), isNull);
      final r = l.aplicar(docs: [doc('REQ-1', 'cotizado')], cambiados: {}, deCache: false)!;
      expect(r.single.estadoActual, EstadoTicket.cotizado);
    });

    test('un ticket borrado sale y uno ilegible no corta la escucha', () {
      final l = ListaTicketsEnVivo()..aplicar(docs: [doc('REQ-1', 'comercial'), doc('REQ-2', 'comercial')], cambiados: {'REQ-1', 'REQ-2'}, deCache: false);
      final malo = DocTicketVivo(id: 'REQ-3', datos: () => throw const FormatException('malo'));
      final r = l.aplicar(docs: [doc('REQ-2', 'comercial'), malo], cambiados: {'REQ-1', 'REQ-3'}, deCache: false)!;
      expect(r.map((t) => t.id), ['REQ-2']);
    });
  });
}
