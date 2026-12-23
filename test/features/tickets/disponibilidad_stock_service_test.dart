// test/features/tickets/disponibilidad_stock_service_test.dart
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/inventario/domain/entities/item_inventario_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/disponibilidad_stock_service.dart';
import 'package:flutter_test/flutter_test.dart';

typedef D = DisponibilidadStockService;

// [aprobado]: reserva OFICIAL (requerimientos ya en Costos); por defecto igual
// a [reservado] (todo lo apartado ya está aprobado).
ItemInventarioEntity inv({required double disponible, required double reservado, double? aprobado}) => ItemInventarioEntity(
      codigo: 'INS1',
      descripcion: 'Repuesto',
      stockDisponible: disponible,
      stockReservado: reservado,
      stockReservadoAprobado: aprobado ?? reservado,
      fechaActualizacion: DateTime(2026, 11, 17),
    );

TicketEntity ticket({required TipoEquipo equipo, bool flujo = false, TipoRequerimiento tipo = TipoRequerimiento.reparacion}) =>
    TicketEntity(
      id: 'REQ-1',
      estadoActual: EstadoTicket.compras,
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
      historialEventos: const [],
      tipoRequerimiento: tipo,
      lugarAtencion: LugarAtencion.taller,
      esRegistroCompleto: true,
      usaFlujoReportesAutomaticos: flujo,
    );

void main() {
  group('netoParaTicket', () {
    test('sin reservas: es el stock físico', () {
      expect(D.netoParaTicket(stockDisponible: 10, stockReservado: 0, reservaPropia: 0), 10);
    });

    test('reserva de otros tickets: se resta', () {
      expect(D.netoParaTicket(stockDisponible: 10, stockReservado: 7, reservaPropia: 0), 3);
    });

    test('reserva propia: no se cuenta contra sí mismo', () {
      // 10 físicos; reservado 7 = 5 propios + 2 de otros -> al ticket le quedan 8
      expect(D.netoParaTicket(stockDisponible: 10, stockReservado: 7, reservaPropia: 5), 8);
    });

    test('nunca es negativo (reservado de más)', () {
      expect(D.netoParaTicket(stockDisponible: 0, stockReservado: 650, reservaPropia: 0), 0);
      expect(D.netoParaTicket(stockDisponible: 4, stockReservado: 3, reservaPropia: 9), 4);
    });
  });

  group('reservaPropia', () {
    test('ticket con flujo automático aparta lo pendiente', () {
      expect(D.reservaPropia(ticket(equipo: TipoEquipo.Caracol), 4), 4);
      expect(D.reservaPropia(ticket(equipo: TipoEquipo.Cosechadora, flujo: true), 2), 2);
    });

    test('ticket sin flujo automático no aparta nada', () {
      expect(D.reservaPropia(ticket(equipo: TipoEquipo.Otros), 4), 0);
      expect(D.reservaPropia(ticket(equipo: TipoEquipo.Caracol, tipo: TipoRequerimiento.ventaRepuesto), 4), 0);
    });

    test('pendiente cero o negativo: nada apartado', () {
      expect(D.reservaPropia(ticket(equipo: TipoEquipo.Caracol), 0), 0);
      expect(D.reservaPropia(ticket(equipo: TipoEquipo.Caracol), -3), 0);
    });
  });

  group('stockParaTicket y alcanza', () {
    test('código sin inventario: null', () {
      expect(D.stockParaTicket(ticket: ticket(equipo: TipoEquipo.Caracol), cantidadPendiente: 2, inventario: null), isNull);
    });

    test('dos tickets piden lo mismo y solo alcanza para uno: el segundo ve que no alcanza', () {
      // 5 físicos; el ticket A apartó 5 y el ticket B apartó 5 -> reservado 10.
      final inventario = inv(disponible: 5, reservado: 10);
      final b = ticket(equipo: TipoEquipo.Caracol);
      final stockB = D.stockParaTicket(ticket: b, cantidadPendiente: 5, inventario: inventario)!;
      // Contando su propia reserva (5) quedan 5 de otros: 5 - 5 = 0 para B.
      expect(stockB, 0);
      expect(D.alcanza(stockParaTicket: stockB, cantidadPendiente: 5), isFalse);
    });

    test('ticket cuyo stock está apartado solo por él: sí alcanza', () {
      final inventario = inv(disponible: 5, reservado: 5);
      final a = ticket(equipo: TipoEquipo.Caracol);
      final stockA = D.stockParaTicket(ticket: a, cantidadPendiente: 5, inventario: inventario)!;
      expect(stockA, 5);
      expect(D.alcanza(stockParaTicket: stockA, cantidadPendiente: 5), isTrue);
    });

    test('despacho parcial: solo cuenta lo que falta por despachar', () {
      // Quedan 2 por despachar; físico 4; reservado 2 (todo propio) -> 4 disponibles.
      final inventario = inv(disponible: 4, reservado: 2);
      final t = ticket(equipo: TipoEquipo.Caracol);
      expect(D.stockParaTicket(ticket: t, cantidadPendiente: 2, inventario: inventario), 4);
    });

    test('ticket sin flujo automático: los reservados de otros le restan completos', () {
      final inventario = inv(disponible: 10, reservado: 8);
      final t = ticket(equipo: TipoEquipo.Otros);
      expect(D.stockParaTicket(ticket: t, cantidadPendiente: 5, inventario: inventario), 2);
    });

    test('lo reservado SIN aprobar (aún no llega a Costos) no resta: solo es guía', () {
      final inventario = inv(disponible: 10, reservado: 8, aprobado: 3);
      final t = ticket(equipo: TipoEquipo.Otros);
      expect(D.stockParaTicket(ticket: t, cantidadPendiente: 5, inventario: inventario), 7);
    });
  });
}
