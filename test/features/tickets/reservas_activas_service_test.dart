// test/features/tickets/reservas_activas_service_test.dart
//
// Reparto del stock por orden de llegada (fecha de la Evaluación Técnica) y
// armado de las reservas activas desde los tickets.
import 'package:aquaspot_postventa/core/enum/proceso_auditoria.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/inventario/domain/entities/item_inventario_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evaluacion_tecnica_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evento_auditoria_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/item_despacho_bodega_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/repuesto_registrado_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/reserva_ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/disponibilidad_stock_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/reservas_activas_service.dart';
import 'package:flutter_test/flutter_test.dart';

TicketEntity ticket(
  String id, {
  TipoEquipo equipo = TipoEquipo.Caracol,
  EstadoTicket estado = EstadoTicket.compras,
  List<RepuestoRegistradoEntity> repuestos = const [],
  List<ItemDespachoBodegaEntity> items = const [],
  DateTime? evaluado,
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
        if (evaluado != null)
          EventoAuditoriaEntity(
            accion: 'EVALUACION',
            usuarioNombre: 'u',
            usuarioRol: 'r',
            timestamp: evaluado,
            proceso: ProcesoAuditoria.evaluacion,
            hito: HitoProceso.fin,
          ),
      ],
      tipoRequerimiento: TipoRequerimiento.reparacion,
      lugarAtencion: LugarAtencion.taller,
      esRegistroCompleto: true,
      evaluacionTecnica: EvaluacionTecnicaEntity(urlsAdjuntosPdf: const [], repuestosTaller: repuestos),
      itemsDespachoBodega: items,
    );

RepuestoRegistradoEntity rep(String codigo, double cantidad) =>
    RepuestoRegistradoEntity(codigo: codigo, descripcion: 'x', cantidad: cantidad);

// Reserva ya aprobada (oficial) salvo que se indique lo contrario.
ReservaTicket r(String id, double cant, int dia, {bool aprobada = true}) => ReservaTicket(
      ticketId: id,
      codigo: 'PRT000061',
      cantidad: cant,
      fecha: DateTime(2026, 11, dia),
      aprobada: aprobada,
      fechaAprobada: aprobada ? DateTime(2026, 11, dia) : null,
    );

typedef D = DisponibilidadStockService;

void main() {
  group('asignadoPorOrden (caso real del serpentín: 10 en bodega, 16 pedidos)', () {
    final reservas = [
      r('REQ-00111', 1, 1),
      r('REQ-00117', 1, 2),
      r('REQ-00121', 1, 3),
      r('REQ-00131', 1, 4),
      r('REQ-00145', 1, 5),
      r('REQ-00152', 10, 6),
      r('REQ-00153', 1, 7),
    ];

    test('los primeros en reservar quedan cubiertos', () {
      for (final id in ['REQ-00111', 'REQ-00117', 'REQ-00121', 'REQ-00131', 'REQ-00145']) {
        expect(D.asignadoPorOrden(ticketId: id, stockDisponible: 10, reservas: reservas), 1, reason: id);
      }
    });

    test('al de 10 le toca lo que queda (5) y al último nada', () {
      expect(D.asignadoPorOrden(ticketId: 'REQ-00152', stockDisponible: 10, reservas: reservas), 5);
      expect(D.asignadoPorOrden(ticketId: 'REQ-00153', stockDisponible: 10, reservas: reservas), 0);
    });

    test('el orden lo da la fecha, no el orden de la lista', () {
      final desordenadas = reservas.reversed.toList();
      expect(D.asignadoPorOrden(ticketId: 'REQ-00111', stockDisponible: 10, reservas: desordenadas), 1);
      expect(D.asignadoPorOrden(ticketId: 'REQ-00152', stockDisponible: 10, reservas: desordenadas), 5);
    });

    test('ticket que no aparta: le queda lo que sobre después de todas las reservas', () {
      expect(D.asignadoPorOrden(ticketId: 'VENTA-1', stockDisponible: 10, reservas: reservas), 0);
      expect(D.asignadoPorOrden(ticketId: 'VENTA-1', stockDisponible: 20, reservas: reservas), 4);
    });

    test('sin fecha va al final; empate de fecha se ordena por id', () {
      final rs = [
        const ReservaTicket(ticketId: 'A', codigo: 'X', cantidad: 3),
        ReservaTicket(ticketId: 'C', codigo: 'X', cantidad: 3, fecha: DateTime(2026, 1, 1)),
        ReservaTicket(ticketId: 'B', codigo: 'X', cantidad: 3, fecha: DateTime(2026, 1, 1)),
      ];
      expect(D.asignadoPorOrden(ticketId: 'B', stockDisponible: 4, reservas: rs), 3);
      expect(D.asignadoPorOrden(ticketId: 'C', stockDisponible: 4, reservas: rs), 1);
      expect(D.asignadoPorOrden(ticketId: 'A', stockDisponible: 4, reservas: rs), 0);
    });

    test('stock negativo o cero: nadie recibe', () {
      expect(D.asignadoPorOrden(ticketId: 'REQ-00111', stockDisponible: -3, reservas: reservas), 0);
    });
  });

  group('stockParaTicket con reservas', () {
    final inventario = ItemInventarioEntity(
      codigo: 'PRT000061',
      descripcion: 'Serpentin',
      stockDisponible: 10,
      stockReservado: 16,
      stockReservadoAprobado: 16,
      fechaActualizacion: DateTime(2026, 11, 17),
    );

    test('con la lista de reservas reparte por orden (no usa el contador)', () {
      final t = ticket('REQ-00152');
      final reservas = [r('REQ-00111', 1, 1), r('REQ-00152', 10, 6)];
      expect(D.stockParaTicket(ticket: t, cantidadPendiente: 10, inventario: inventario, reservasDelCodigo: reservas), 9);
    });

    test('sin la lista usa el contador como antes', () {
      final t = ticket('REQ-00152');
      expect(D.stockParaTicket(ticket: t, cantidadPendiente: 10, inventario: inventario), 4);
    });
  });

  group('ReservasActivasService.porCodigo', () {
    test('pendiente = pedido menos despachado, con la fecha de la evaluación', () {
      final t = ticket('REQ-1',
          repuestos: [rep('prt000061 ', 3), rep('INS1', 2)],
          items: const [
            ItemDespachoBodegaEntity(
                codigo: 'PRT000061', descripcion: 'x', unidad: 'U', cantidadSolicitada: 3, stockDisponibleAlEvaluar: 0, cantidadDespachada: 1),
          ],
          evaluado: DateTime(2026, 11, 3));
      final m = ReservasActivasService.porCodigo([t]);
      expect(m['PRT000061']!.single.cantidad, 2);
      expect(m['PRT000061']!.single.fecha, DateTime(2026, 11, 3));
      expect(m['INS1']!.single.cantidad, 2);
    });

    test('no aparta: sin flujo automático, ya pasó Proceso de Trabajo, anulado o todo despachado', () {
      final m = ReservasActivasService.porCodigo([
        ticket('OTROS', equipo: TipoEquipo.Otros, repuestos: [rep('A', 1)]),
        ticket('FACT', estado: EstadoTicket.validacionFacturacion, repuestos: [rep('A', 1)]),
        ticket('ANUL', estado: EstadoTicket.anulado, repuestos: [rep('A', 1)]),
        ticket('DESP',
            repuestos: [rep('A', 1)],
            items: const [
              ItemDespachoBodegaEntity(
                  codigo: 'A', descripcion: 'x', unidad: 'U', cantidadSolicitada: 1, stockDisponibleAlEvaluar: 0, cantidadDespachada: 1),
            ]),
      ]);
      expect(m['A'], isNull);
    });

    test('ticket antiguo sin evento de evaluación: usa la fecha de creación (o ninguna)', () {
      final t = ticket('REQ-2', repuestos: [rep('A', 1)]);
      final m = ReservasActivasService.porCodigo([t]);
      expect(m['A']!.single.ticketId, 'REQ-2');
    });
  });
}
