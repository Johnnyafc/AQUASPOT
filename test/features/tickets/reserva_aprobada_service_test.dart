// test/features/tickets/reserva_aprobada_service_test.dart
//
// Reserva OFICIAL (aprobada): cuándo un requerimiento la tiene, el reparto
// solo entre aprobados por fecha de paso a Costos, la guía de compra y la
// sincronización tras un cambio de estado.
import 'package:aquaspot_postventa/core/enum/proceso_auditoria.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/inventario/domain/entities/item_inventario_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evaluacion_tecnica_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evento_auditoria_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/repuesto_registrado_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/reserva_ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/ticket_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/disponibilidad_stock_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/reserva_aprobada_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/reservas_activas_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/sincronizar_reserva_stock_usecase.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

typedef D = DisponibilidadStockService;
typedef A = ReservaAprobadaService;

EventoAuditoriaEntity evento(ProcesoAuditoria proceso, DateTime fecha, {String accion = 'X'}) => EventoAuditoriaEntity(
      accion: accion,
      usuarioNombre: 'u',
      usuarioRol: 'r',
      timestamp: fecha,
      proceso: proceso,
      hito: HitoProceso.fin,
    );

TicketEntity ticket(
  String id, {
  EstadoTicket estado = EstadoTicket.compras,
  TipoEquipo equipo = TipoEquipo.Caracol,
  TipoRequerimiento tipo = TipoRequerimiento.reparacion,
  bool evaluado = true,
  bool aplicada = false,
  DateTime? fechaAprobada,
  List<EventoAuditoriaEntity> eventos = const [],
  double cantidad = 6,
}) =>
    TicketEntity(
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
      equipo: equipo,
      fallaReportada: 'x',
      numeroSerie: 'x',
      historialEventos: [
        evento(ProcesoAuditoria.evaluacion, DateTime(2026, 11, 1)),
        ...eventos,
      ],
      tipoRequerimiento: tipo,
      lugarAtencion: LugarAtencion.taller,
      esRegistroCompleto: true,
      evaluacionTecnica: evaluado
          ? EvaluacionTecnicaEntity(
              urlsAdjuntosPdf: const [],
              repuestosTaller: [RepuestoRegistradoEntity(codigo: 'PRT000061', descripcion: 'x', cantidad: cantidad)],
            )
          : null,
      reservaAprobadaAplicada: aplicada,
      fechaReservaAprobada: fechaAprobada,
    );

ReservaTicket res(String id, double cant, int dia, {required bool aprobada}) => ReservaTicket(
      ticketId: id,
      codigo: 'PRT000061',
      cantidad: cant,
      fecha: DateTime(2026, 11, 1),
      aprobada: aprobada,
      fechaAprobada: aprobada ? DateTime(2026, 11, dia) : null,
    );

class _RepoFalso implements ITicketRepository {
  final List<String> liberados = [];
  final List<String> aprobados = [];

  @override
  Future<Either<Failure, void>> liberarReservaPendiente({required String ticketId}) async {
    liberados.add(ticketId);
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> aplicarReservaAprobada({required String ticketId}) async {
    aprobados.add(ticketId);
    return const Right(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('ReservaAprobadaService.estaAprobada', () {
    test('aún en Cotizado (o antes): solo guía de compra, no es oficial', () {
      expect(A.estaAprobada(ticket('A', estado: EstadoTicket.cotizado)), isFalse);
      expect(A.estaAprobada(ticket('A', estado: EstadoTicket.comercial)), isFalse);
    });

    test('desde Costos hasta Proceso de Trabajo: oficial', () {
      for (final e in [EstadoTicket.costos, EstadoTicket.compras, EstadoTicket.bodega, EstadoTicket.procesoTrabajo]) {
        expect(A.estaAprobada(ticket('A', estado: e)), isTrue, reason: e.name);
      }
    });

    test('marcada por el servidor: oficial aunque el estado vuelva atrás', () {
      expect(A.estaAprobada(ticket('A', estado: EstadoTicket.comercial, aplicada: true)), isTrue);
    });

    test('OT evaluada: oficial desde su evaluación', () {
      expect(
        A.estaAprobada(ticket('OT', estado: EstadoTicket.cotizado, tipo: TipoRequerimiento.mantenimientoInterno)),
        isTrue,
      );
    });

    test('no aparta: venta, sin evaluación, terminado o anulado', () {
      expect(A.estaAprobada(ticket('V', tipo: TipoRequerimiento.ventaRepuesto)), isFalse);
      expect(A.estaAprobada(ticket('A', evaluado: false)), isFalse);
      expect(A.estaAprobada(ticket('A', estado: EstadoTicket.finalizado)), isFalse);
      expect(A.estaAprobada(ticket('A', estado: EstadoTicket.anulado)), isFalse);
    });

    test('correspondeAplicar: solo si es oficial y aún no se marcó', () {
      expect(A.correspondeAplicar(ticket('A', estado: EstadoTicket.costos)), isTrue);
      expect(A.correspondeAplicar(ticket('A', estado: EstadoTicket.costos, aplicada: true)), isFalse);
      expect(A.correspondeAplicar(ticket('A', estado: EstadoTicket.cotizado)), isFalse);
    });
  });

  group('ReservaAprobadaService.fechaAprobacion', () {
    test('la fecha guardada manda; si no, la OV anexada; si no, la evaluación', () {
      final conFecha = ticket('A', fechaAprobada: DateTime(2026, 11, 9));
      expect(A.fechaAprobacion(conFecha), DateTime(2026, 11, 9));

      final conOv = ticket('A', eventos: [evento(ProcesoAuditoria.aprobacionCliente, DateTime(2026, 11, 5))]);
      expect(A.fechaAprobacion(conOv), DateTime(2026, 11, 5));

      final garantia = ticket('A', eventos: [
        evento(ProcesoAuditoria.garantia, DateTime(2026, 11, 4), accion: 'GARANTÍA APROBADA - SERVICIO'),
      ]);
      expect(A.fechaAprobacion(garantia), DateTime(2026, 11, 4));

      expect(A.fechaAprobacion(ticket('A')), DateTime(2026, 11, 1));
    });

    test('porCodigo marca cada reserva como aprobada o guía', () {
      final porCodigo = ReservasActivasService.porCodigo([
        ticket('REQ-140', estado: EstadoTicket.compras, fechaAprobada: DateTime(2026, 11, 3)),
        ticket('REQ-150', estado: EstadoTicket.cotizado, cantidad: 4),
      ])['PRT000061']!;
      final r140 = porCodigo.firstWhere((r) => r.ticketId == 'REQ-140');
      final r150 = porCodigo.firstWhere((r) => r.ticketId == 'REQ-150');
      expect(r140.aprobada, isTrue);
      expect(r140.fechaAprobada, DateTime(2026, 11, 3));
      expect(r150.aprobada, isFalse);
      expect(r150.fechaAprobada, isNull);
    });
  });

  group('Disponibilidad OFICIAL (serpentín: 10 en bodega)', () {
    final reservas = [
      res('REQ-140', 6, 3, aprobada: true),
      res('REQ-145', 6, 7, aprobada: true),
      res('REQ-150', 4, 0, aprobada: false), // aún en Cotizado
    ];

    test('el primero en pasar a Costos queda cubierto; al segundo le toca lo que queda', () {
      expect(D.asignadoOficial(ticketId: 'REQ-140', stockDisponible: 10, reservas: reservas), 6);
      expect(D.asignadoOficial(ticketId: 'REQ-145', stockDisponible: 10, reservas: reservas), 4);
    });

    test('lo apartado sin aprobar NO se descuenta: sigue disponible para otros', () {
      // Un requerimiento sin reserva aprobada ve el stock menos solo lo aprobado.
      final soloUnoAprobado = [res('REQ-140', 6, 3, aprobada: true), res('REQ-150', 4, 0, aprobada: false)];
      expect(D.asignadoOficial(ticketId: 'REQ-999', stockDisponible: 10, reservas: soloUnoAprobado), 4);
      expect(D.asignadoOficial(ticketId: 'REQ-150', stockDisponible: 10, reservas: soloUnoAprobado), 4);
    });

    test('el orden lo da la fecha de paso a Costos, no la de la evaluación', () {
      final invertidas = [res('REQ-140', 6, 9, aprobada: true), res('REQ-145', 6, 2, aprobada: true)];
      expect(D.asignadoOficial(ticketId: 'REQ-145', stockDisponible: 10, reservas: invertidas), 6);
      expect(D.asignadoOficial(ticketId: 'REQ-140', stockDisponible: 10, reservas: invertidas), 4);
    });

    test('guía de compra y aprobado por otros', () {
      expect(D.guiaSinOv(ticketId: 'REQ-145', reservas: reservas), 4);
      expect(D.guiaSinOv(ticketId: 'REQ-150', reservas: reservas), 0);
      expect(D.aprobadoPorOtros(ticketId: 'REQ-145', reservas: reservas), 6);
    });

    test('sin la lista de reservas usa el contador oficial', () {
      final inventario = ItemInventarioEntity(
        codigo: 'PRT000061',
        descripcion: 'Serpentin',
        stockDisponible: 10,
        stockReservado: 16,
        stockReservadoAprobado: 12,
        fechaActualizacion: DateTime(2026, 11, 19),
      );
      // Ticket aprobado con 6 propios: 10 - (12 - 6) = 4.
      expect(D.stockParaTicket(ticket: ticket('REQ-145'), cantidadPendiente: 6, inventario: inventario), 4);
      // Ticket aún en Cotizado: no tiene reserva oficial, 10 - 12 -> 0.
      expect(
        D.stockParaTicket(ticket: ticket('REQ-150', estado: EstadoTicket.cotizado), cantidadPendiente: 4, inventario: inventario),
        0,
      );
    });
  });

  group('SincronizarReservaStockUseCase', () {
    test('al pasar a Costos aplica la reserva oficial', () async {
      final repo = _RepoFalso();
      await SincronizarReservaStockUseCase(repo)(ticket('A', estado: EstadoTicket.costos));
      expect(repo.aprobados, ['A']);
      expect(repo.liberados, isEmpty);
    });

    test('ya aplicada o aún en Cotizado: no hace nada', () async {
      final repo = _RepoFalso();
      final uc = SincronizarReservaStockUseCase(repo);
      await uc(ticket('A', estado: EstadoTicket.compras, aplicada: true));
      await uc(ticket('B', estado: EstadoTicket.cotizado));
      expect(repo.aprobados, isEmpty);
      expect(repo.liberados, isEmpty);
    });

    test('al terminar (finalizado, entrega, validación, anulado) libera', () async {
      final repo = _RepoFalso();
      final uc = SincronizarReservaStockUseCase(repo);
      for (final e in [
        EstadoTicket.finalizado,
        EstadoTicket.entrega,
        EstadoTicket.validacionFacturacion,
        EstadoTicket.anulado,
      ]) {
        await uc(ticket(e.name, estado: e));
      }
      expect(repo.liberados, ['finalizado', 'entrega', 'validacionFacturacion', 'anulado']);
    });

    test('venta de repuesto: no reserva ni libera', () async {
      final repo = _RepoFalso();
      await SincronizarReservaStockUseCase(repo)(ticket('V', tipo: TipoRequerimiento.ventaRepuesto, estado: EstadoTicket.finalizado));
      expect(repo.liberados, isEmpty);
      expect(repo.aprobados, isEmpty);
    });
  });
}
