// test/features/tickets/despacho_paralelo_test.dart
//
// Compras y Bodega sobre el mismo ticket a la vez: ninguna borra lo de la otra.
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/tickets/data/models/ticket_model.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/cambio_despacho.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/item_despacho_bodega_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/registro_despacho_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/ticket_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/estado_despacho_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/cambios_despacho_usecase.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

final ahora = DateTime(2026, 12, 29, 10);

ItemDespachoBodegaEntity item(String codigo, {double pide = 2, double lleva = 0, bool check = false, double stock = 0}) =>
    ItemDespachoBodegaEntity(
      codigo: codigo,
      descripcion: 'Repuesto $codigo',
      unidad: 'UND',
      cantidadSolicitada: pide,
      stockDisponibleAlEvaluar: stock,
      validadoPorCompras: check,
      cantidadDespachada: lleva,
    );

RegistroDespachoEntity picking(String id, Map<String, double> items, {bool foto = false, String quien = 'Ana'}) =>
    RegistroDespachoEntity(
      id: id,
      fecha: ahora,
      usuarioNombre: quien,
      usuarioId: 'u',
      items: [
        for (final e in items.entries)
          DetalleItemDespachadoEntity(codigo: e.key, descripcion: e.key, unidad: 'UND', cantidad: e.value),
      ],
      fotosEvidenciasUrls: foto ? const ['f'] : const [],
    );

TicketEntity ticket(List<ItemDespachoBodegaEntity> items, {EstadoTicket estado = EstadoTicket.compras}) =>
    TicketModel.fromJson({'id': 'REQ-1', 'estadoActual': estado.name, 'equipo': 'Caracol', 'codigoProyecto': 'P-1'})
        .copyWith(itemsDespachoBodega: items);

/// Guarda como el servidor: solo los campos que trae el cambio.
class _Servidor implements ITicketRepository {
  TicketEntity t;
  int escrituras = 0;
  _Servidor(this.t);

  @override
  Future<Either<Failure, TicketEntity>> actualizarDespachoEnTransaccion({
    required String ticketId,
    required CambioDespacho Function(TicketEntity actual) aplicar,
  }) async {
    try {
      final c = aplicar(t);
      if (c.items != null || c.estadoNuevo != null || c.estadoDespacho != null || c.evento != null) escrituras++;
      t = t.copyWith(
        itemsDespachoBodega: c.items,
        historialDespachos: [...t.historialDespachos, ?c.despachoNuevo],
        tiemposOperativos: c.tiempos,
        gestionCompras: c.gestionCompras,
        estadoActual: c.estadoNuevo,
        estadoDespacho: c.estadoDespacho,
        pickingIniciadoPor: c.pickingIniciado?.nombre,
        historialEventos: [...t.historialEventos, ?c.evento],
      );
      return Right(t);
    } on CambioDespachoRechazado catch (e) {
      return Left(ValidationFailure(e.mensaje));
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Servidor servidor;
  late CambiosDespachoUseCase uc;
  void con(TicketEntity t) {
    servidor = _Servidor(t);
    uc = CambiosDespachoUseCase(servidor, ahora: () => ahora);
  }

  String? rechazo(Either<Failure, TicketEntity> r) => r.fold((f) => f.message, (_) => null);
  ItemDespachoBodegaEntity del(String c) => servidor.t.itemsDespachoBodega.firstWhere((i) => i.codigo == c);

  Future<Either<Failure, TicketEntity>> despachar(TicketEntity visto, RegistroDespachoEntity r) => uc.registrarDespacho(
      ticketId: 'REQ-1', items: visto.itemsDespachoBodega, registro: r, nombreUsuario: 'Ana', rolUsuario: 'BODEGA');
  Future<Either<Failure, TicketEntity>> validar(TicketEntity visto, List<ItemDespachoBodegaEntity> items,
          [DestinoValidacion d = DestinoValidacion.ninguno]) =>
      uc.validarRepuestos(ticket: visto, items: items, destino: d, nombreUsuario: 'Luis', rolUsuario: 'COMPRAS');

  group('Compras guarda con la pantalla abierta desde antes', () {
    test('no borra el picking ni lo despachado por Bodega', () async {
      final visto = ticket([item('A', check: true), item('B')]);
      con(visto);
      await despachar(visto, picking('P1', {'A': 2}));
      await validar(visto, [item('A', check: true), item('B', check: true)]);
      expect(servidor.t.historialDespachos.map((d) => d.id), ['P1']);
      expect(del('A').cantidadDespachada, 2);
      expect(del('A').despachadoPor, 'Ana');
      expect(del('B').validadoPorCompras, isTrue);
      expect(servidor.t.estadoDespacho, EstadoDespachoService.despachoParcial);
    });

    test('la orden de compra tampoco lo borra y conserva las órdenes ya subidas', () async {
      final visto = ticket([item('A', check: true)], estado: EstadoTicket.costos);
      con(visto);
      await despachar(visto, picking('P1', {'A': 1}));
      for (final url in ['oc1', 'oc2']) {
        await uc.registrarOrdenCompra(
            ticket: visto, urlsOrdenCompra: [url], observacion: '', items: visto.itemsDespachoBodega, nombreUsuario: 'L', rolUsuario: 'C');
      }
      expect(del('A').cantidadDespachada, 1);
      expect(servidor.t.historialDespachos, hasLength(1));
      expect(servidor.t.gestionCompras!.urlsOrdenCompra, ['oc1', 'oc2']);
      expect(servidor.t.estadoActual, EstadoTicket.compras);
    });

    test('no devuelve el ticket a Bodega si el picking ya se finalizó', () async {
      final visto = ticket([item('A', check: true)]);
      con(visto.copyWith(estadoActual: EstadoTicket.procesoTrabajo));
      await validar(visto, visto.itemsDespachoBodega, DestinoValidacion.bodega);
      expect(servidor.t.estadoActual, EstadoTicket.procesoTrabajo);
      expect(servidor.t.historialEventos.last.accion, isNot(contains('TRANSFERENCIA')));
      expect(servidor.t.historialEventos.last.habilita, isEmpty);
    });

    test('sí lo transfiere a Bodega en el caso normal', () async {
      final visto = ticket([item('A', check: true)]);
      con(visto);
      await validar(visto, visto.itemsDespachoBodega, DestinoValidacion.bodega);
      expect(servidor.t.estadoActual, EstadoTicket.bodega);
    });

    test('se rechaza si lo anularon o lo devolvieron a Comercial', () async {
      final visto = ticket([item('A', check: true)]);
      for (final e in [EstadoTicket.anulado, EstadoTicket.comercial]) {
        con(visto.copyWith(estadoActual: e));
        expect(rechazo(await validar(visto, visto.itemsDespachoBodega, DestinoValidacion.bodega)), isNotNull);
        expect(servidor.t.estadoActual, e);
        expect(servidor.escrituras, 0);
      }
    });

    test('un check que Compras no tocó no deshace el puesto mientras tanto; quitarlo a propósito sí', () async {
      final visto = ticket([item('A'), item('B', check: true)]);
      con(ticket([item('A', check: true), item('B', check: true)]));
      await validar(visto, [item('A'), item('B')]);
      expect(del('A').validadoPorCompras, isTrue);
      expect(del('B').validadoPorCompras, isFalse);
    });

    test('un código creado por Costos mientras tanto se conserva', () async {
      final visto = ticket([item('A')]);
      con(ticket([item('A'), item('NUEVO')]));
      await validar(visto, [item('A', check: true)]);
      expect(servidor.t.itemsDespachoBodega.map((i) => i.codigo), ['A', 'NUEVO']);
    });
  });

  group('Bodega', () {
    test('al despachar no borra el check que Compras puso mientras tanto', () async {
      final visto = ticket([item('A', check: true), item('B')]);
      con(visto);
      await validar(visto, [item('A', check: true), item('B', check: true)]);
      await despachar(visto, picking('P1', {'A': 2}));
      expect(del('B').validadoPorCompras, isTrue);
      expect(del('A').cantidadDespachada, 2);
    });

    test('abrir la ventana solo guarda stock, y nada si no cambió', () async {
      final visto = ticket([item('A'), item('B')]);
      con(ticket([item('A', check: true, lleva: 1), item('B')], estado: EstadoTicket.bodega));
      await uc.sincronizarStock(ticketId: 'REQ-1', items: [item('A', stock: 5), item('B')]);
      expect((del('A').cantidadDespachada, del('A').validadoPorCompras, del('A').stockDisponibleAlEvaluar), (1, true, 5));
      expect(servidor.t.estadoActual, EstadoTicket.bodega);
      expect(servidor.escrituras, 1);
      await uc.sincronizarStock(ticketId: 'REQ-1', items: servidor.t.itemsDespachoBodega);
      expect(servidor.escrituras, 1);
      expect(visto.itemsDespachoBodega.first.cantidadDespachada, 0);
    });

    test('dos bodegueros: el segundo no pisa ni repite el picking del primero', () async {
      final visto = ticket([item('A', check: true), item('B', check: true)]);
      con(visto);
      expect(rechazo(await despachar(visto, picking('P1', {'A': 2}))), isNull);
      expect(rechazo(await despachar(visto, picking('P1', {'B': 2}, quien: 'Beto'))), contains('Ana acaba de registrar'));
      expect(rechazo(await despachar(visto, picking('P2', {'B': 2}))), contains('esperando su evidencia'));
      servidor.t = servidor.t.copyWith(historialDespachos: [picking('P1', {'A': 2}, foto: true)]);
      expect(rechazo(await despachar(visto, picking('P2', {'A': 2}))), contains('ya fue despachado'));
      expect(rechazo(await despachar(visto, picking('P2', {'B': 2}))), isNull);
      expect(del('A').cantidadDespachada, 2);
      expect(del('B').cantidadDespachada, 2);
    });

    test('iniciar dos veces: avisa quién lo inició', () async {
      con(ticket([item('A', check: true)]));
      await uc.iniciarPicking(ticketId: 'REQ-1', nombreUsuario: 'Ana', rolUsuario: 'B');
      expect(rechazo(await uc.iniciarPicking(ticketId: 'REQ-1', nombreUsuario: 'Beto', rolUsuario: 'B')), contains('por Ana'));
      expect(servidor.t.pickingIniciadoPor, 'Ana');
    });

    test('finalizar decide con el ticket actual', () async {
      con(ticket([item('A', check: true)]).copyWith(estadoDespacho: EstadoDespachoService.pickingEnCurso));
      Future<Either<Failure, TicketEntity>> fin() =>
          uc.finalizarPicking(ticketId: 'REQ-1', nombreUsuario: 'Ana', rolUsuario: 'B');
      expect(rechazo(await fin()), contains('Faltan repuestos'));
      servidor.t = servidor.t.copyWith(
          itemsDespachoBodega: [item('A', check: true, lleva: 2)], historialDespachos: [picking('P1', {'A': 2}, foto: true)]);
      expect(rechazo(await fin()), isNull);
      expect(servidor.t.estadoActual, EstadoTicket.procesoTrabajo);
      expect(servidor.t.estadoDespacho, EstadoDespachoService.pickingFinalizado);
      expect(rechazo(await fin()), contains('ya fue finalizado'));
    });

    test('código repetido en la lista: reparte sin pasarse de lo pedido', () async {
      final visto = ticket([item('A', check: true, pide: 1), item('A', check: true, pide: 3)]);
      con(visto);
      await despachar(visto, picking('P1', {'A': 3}));
      expect(servidor.t.itemsDespachoBodega.map((i) => i.cantidadDespachada), [1, 2]);
    });

    test('ticket sin lista guardada: queda la de la pantalla con lo despachado', () async {
      con(ticket(const []));
      await despachar(ticket([item('A', check: true, lleva: 2)]), picking('P1', {'A': 2}));
      expect(del('A').cantidadDespachada, 2);
    });
  });
}
