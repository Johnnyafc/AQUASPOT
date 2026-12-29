// test/features/tickets/taller_en_paralelo_test.dart
//
// Proceso de Trabajo con varias personas en el mismo ticket: cada acción se
// aplica sobre el ticket de ese momento y nadie borra lo del otro.
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/tickets/data/models/ticket_model.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/cambio_despacho.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/cambio_taller.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evidencia_trabajo_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/item_despacho_bodega_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/orden_recepcion_repuestos_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/registro_despacho_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/ticket_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/estado_despacho_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/cambios_taller_usecase.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

final ahora = DateTime(2026, 12, 29, 10);
const autor = (nombre: 'Sara', rol: 'SUPERVISOR');

RegistroDespachoEntity picking(String id, String codigo) => RegistroDespachoEntity(
      id: id,
      fecha: ahora,
      usuarioNombre: 'Ana',
      usuarioId: 'u',
      items: [DetalleItemDespachadoEntity(codigo: codigo, descripcion: codigo, unidad: 'UND', cantidad: 2)],
      fotosEvidenciasUrls: const ['f'],
    );

/// Dos repuestos despachados en dos pickings; trabajo iniciado.
TicketEntity ticket({EstadoTicket estado = EstadoTicket.procesoTrabajo}) =>
    TicketModel.fromJson({'id': 'REQ-1', 'estadoActual': estado.name, 'equipo': 'Caracol'}).copyWith(
      trabajoIniciado: true,
      estadoDespacho: EstadoDespachoService.pickingFinalizado,
      itemsDespachoBodega: [
        for (final c in ['A', 'B'])
          ItemDespachoBodegaEntity(
            codigo: c,
            descripcion: c,
            unidad: 'UND',
            cantidadSolicitada: 2,
            stockDisponibleAlEvaluar: 2,
            validadoPorCompras: true,
            cantidadDespachada: 2,
          ),
      ],
      historialDespachos: [picking('P1', 'A'), picking('P2', 'B')],
    );

class _Servidor implements ITicketRepository {
  TicketEntity t;
  CambioTaller? ultimo;
  _Servidor(this.t);

  @override
  Future<Either<Failure, TicketEntity>> actualizarTallerEnTransaccion({
    required String ticketId,
    required CambioTaller Function(TicketEntity actual) aplicar,
  }) async {
    try {
      final c = ultimo = aplicar(t);
      t = t.copyWith(
        ordenesRecepcion: c.ordenes,
        materialesValidadosEnTaller: c.materialesValidados == null ? null : true,
        trabajoIniciado: c.iniciaTrabajo ? true : null,
        evidenciaTrabajo: c.evidencia,
        tecnicosAsignados: c.tecnicos,
        diagnosticoFallas: c.diagnostico?.fallas,
        urlInformeTecnico: c.urlInformeTecnico,
        estadoActual: c.estadoNuevo,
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
  late CambiosTallerUseCase uc;
  void con(TicketEntity t) {
    servidor = _Servidor(t);
    uc = CambiosTallerUseCase(servidor, ahora: () => ahora);
  }

  String? rechazo(Either<Failure, TicketEntity> r) => r.fold((f) => f.message, (_) => null);
  OrdenRecepcionRepuestosEntity orden(String id) => servidor.t.ordenesRecepcion.firstWhere((o) => o.id == id);

  Future<Either<Failure, TicketEntity>> asignar(String id, String pick) => uc.asignarRetiro(
      ticketId: 'REQ-1', ordenId: id, pickingId: pick, tecnicoId: 't', tecnicoNombre: 'Teo', supervisor: autor);
  Future<Either<Failure, TicketEntity>> confirmar(TicketEntity visto, String id, {double recibe = 2}) => uc.confirmarRetiro(
        visto: visto,
        ordenId: id,
        items: [
          for (final i in orden(id).items) i.copyWith(cantidadRecibidaTecnico: recibe, validado: recibe == 2),
        ],
        observacion: null,
        urlsHojaFirmada: const ['h'],
        urlsMateriales: const ['m'],
        tecnico: (nombre: 'Teo', rol: 'TECNICO'),
      );
  Future<Either<Failure, TicketEntity>> evidencia() => uc.registrarEvidencia(
        ticketId: 'REQ-1',
        evidencia: const EvidenciaTrabajoEntity(fotosUrls: ['f1'], videosUrls: ['v1'], nombreTecnico: 'Teo'),
        tecnicos: const ['Teo'],
        fallas: const [],
        rondaDiagnostico: 2,
        autor: autor,
      );

  group('Órdenes de retiro', () {
    test('dos supervisores asignan el mismo picking: el segundo se rechaza y no se pierde la primera', () async {
      con(ticket());
      expect(rechazo(await asignar('O1', 'P1')), isNull);
      expect(rechazo(await asignar('O2', 'P1')), isNotNull);
      expect(servidor.t.ordenesRecepcion.map((o) => o.id), ['O1']);
      expect(orden('O1').items.map((i) => (i.codigo, i.cantidadDespachadaBodega)), [('A', 2)]);
    });

    test('el técnico confirma mientras el supervisor la anula: gana el primero', () async {
      con(ticket());
      await asignar('O1', 'P1');
      final visto = servidor.t;
      await uc.anularRetiro(ticketId: 'REQ-1', ordenId: 'O1', motivo: 'error', autor: autor);
      expect(rechazo(await confirmar(visto, 'O1')), contains('anulada por Sara'));
      expect(orden('O1').estaAnulada, isTrue);

      await asignar('O2', 'P1');
      final visto2 = servidor.t;
      expect(rechazo(await confirmar(visto2, 'O2')), isNull);
      expect(rechazo(await uc.anularRetiro(ticketId: 'REQ-1', ordenId: 'O2', motivo: 'x', autor: autor)), isNotNull);
      expect(rechazo(await confirmar(visto2, 'O2')), contains('ya fue confirmada'));
      expect(orden('O2').estado, EstadoOrdenRecepcion.recibidoTotal);
    });

    test('certificar un lote no borra la orden creada mientras tanto', () async {
      con(ticket());
      await asignar('O1', 'P1');
      await confirmar(servidor.t, 'O1');
      expect(rechazo(await uc.validarMateriales(ticketId: 'REQ-1', supervisor: autor)), contains('Hay repuestos en bodega'));
      await uc.validarConsumoLote(ticketId: 'REQ-1', ordenId: 'O1', supervisor: autor);
      expect(rechazo(await asignar('O2', 'P2')), isNull);
      // Otra pantalla, abierta antes de O2, vuelve a certificar O1.
      await uc.validarConsumoLote(ticketId: 'REQ-1', ordenId: 'O1', supervisor: autor);
      expect(servidor.t.ordenesRecepcion.map((o) => o.id), ['O1', 'O2']);
      expect(rechazo(await uc.validarConsumoLote(ticketId: 'REQ-1', ordenId: 'O2', supervisor: autor)), isNotNull,
          reason: 'aún no se retira');
      await confirmar(servidor.t, 'O2');
      expect(rechazo(await uc.validarMateriales(ticketId: 'REQ-1', supervisor: autor)), isNull);
      expect(servidor.t.ordenesRecepcion.every((o) => o.validadoSupervisor), isTrue);
    });

    test('retiro parcial: queda parcial y se puede completar después', () async {
      con(ticket());
      await asignar('O1', 'P1');
      await confirmar(servidor.t, 'O1', recibe: 1);
      expect(orden('O1').estado, EstadoOrdenRecepcion.recibidoParcial);
      expect(rechazo(await confirmar(servidor.t, 'O1')), isNull);
      expect(orden('O1').estado, EstadoOrdenRecepcion.recibidoTotal);
      expect(orden('O1').urlsHojaFirmada, ['h', 'h']);
    });
  });

  group('Trabajo', () {
    test('la evidencia escribe solo lo suyo y pasa a revisión', () async {
      con(ticket());
      await uc.adjuntarInforme(ticketId: 'REQ-1', url: 'u.pdf', nombreArchivo: 'i.pdf', autor: autor);
      expect(rechazo(await evidencia()), isNull);
      expect(servidor.ultimo!.ordenes, isNull);
      expect(servidor.ultimo!.urlInformeTecnico, isNull);
      expect(servidor.t.urlInformeTecnico, 'u.pdf');
      expect(servidor.t.estadoActual, EstadoTicket.validacionFacturacion);
      expect(servidor.t.evidenciaTrabajo!.videosUrls, ['v1']);
    });

    test('la evidencia no regresa un ticket que ya avanzó, se anuló o volvió atrás', () async {
      for (final e in [EstadoTicket.entrega, EstadoTicket.finalizado, EstadoTicket.anulado]) {
        con(ticket(estado: e));
        expect(rechazo(await evidencia()), isNotNull, reason: e.name);
        expect(servidor.t.estadoActual, e);
        expect(servidor.t.evidenciaTrabajo, isNull);
      }
    });

    test('dos técnicos registran el mismo trabajo: queda la primera evidencia', () async {
      con(ticket());
      await evidencia();
      expect(rechazo(await evidencia()), contains('ya no está en Proceso de Trabajo'));
      expect(servidor.t.historialEventos, hasLength(1));
    });

    test('la evidencia espera al picking que Bodega aún no termina', () async {
      con(ticket().copyWith(estadoDespacho: EstadoDespachoService.pickingEnCurso));
      expect(rechazo(await evidencia()), contains('picking sin finalizar'));
    });

    test('iniciar dos veces no reinicia el tiempo ni repite el evento', () async {
      con(ticket().copyWith(trabajoIniciado: false));
      Future<Either<Failure, TicketEntity>> iniciar() => uc.iniciarTrabajo(ticketId: 'REQ-1', autor: autor);
      await iniciar();
      expect(servidor.ultimo!.tiempos!.taller.fechaInicioTrabajo, ahora);
      expect(rechazo(await iniciar()), isNull);
      expect(servidor.ultimo!.tiempos, isNull);
      expect(servidor.t.historialEventos, hasLength(1));
    });
  });
}
