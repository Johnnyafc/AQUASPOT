// test/features/reportes/reporte_semanal_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/marca_equipo.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evento_auditoria_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/reportes/domain/entities/facturacion_ticket_entity.dart';
import 'package:aquaspot_postventa/features/reportes/domain/entities/reporte_semanal_entity.dart';
import 'package:aquaspot_postventa/features/reportes/domain/services/reporte_semanal_service.dart';

void main() {
  group('ReporteSemanalService', () {
    group('semanaAnterior', () {
      test('semanaAnterior: miércoles', () {
        // Arrange
        final hoy = DateTime(2026, 11, 12);

        // Act
        final (desde, hasta) = ReporteSemanalService.semanaAnterior(hoy);

        // Assert
        expect(desde, equals(DateTime(2026, 11, 2, 0, 0, 0, 0)));
        expect(hasta, equals(DateTime(2026, 11, 8, 23, 59, 59, 999)));
      });

      test('semanaAnterior: lunes', () {
        // Arrange
        final hoy = DateTime(2026, 11, 9);

        // Act
        final (desde, hasta) = ReporteSemanalService.semanaAnterior(hoy);

        // Assert
        expect(desde, equals(DateTime(2026, 11, 2, 0, 0, 0, 0)));
        expect(hasta, equals(DateTime(2026, 11, 8, 23, 59, 59, 999)));
      });
    });

    group('calcular', () {
      test('calcular: filtra por fecha de entrada', () {
        // Arrange
        final t1 = _ticket(id: 'T-1', fecha: DateTime(2026, 11, 1));
        final t2 = _ticket(id: 'T-2', fecha: DateTime(2026, 11, 5));
        final t3 = _ticket(id: 'T-3', fecha: DateTime(2026, 11, 9));
        final filtro = FiltroReporte(
          desde: DateTime(2026, 11, 2),
          hasta: DateTime(2026, 11, 8, 23, 59, 59, 999),
        );
        final hoy = DateTime(2026, 11, 12);

        // Act
        final resultado = ReporteSemanalService.calcular(
          tickets: [t1, t2, t3],
          facturacion: const {},
          filtro: filtro,
          hoy: hoy,
        );

        // Assert
        expect(resultado.filas.length, equals(1));
        expect(resultado.filas.first.ticketId, equals('T-2'));
      });

      test('calcular: excluye mantenimiento interno (OT)', () {
        // Arrange
        final tNormal = _ticket(id: 'T-N', fecha: DateTime(2026, 11, 5));
        final tOt = _ticket(
          id: 'OT-1',
          fecha: DateTime(2026, 11, 5),
          tipo: TipoRequerimiento.mantenimientoInterno,
        );
        final filtro = FiltroReporte(
          desde: DateTime(2026, 11, 2),
          hasta: DateTime(2026, 11, 8, 23, 59, 59, 999),
        );

        // Act
        final resultado = ReporteSemanalService.calcular(
          tickets: [tNormal, tOt],
          facturacion: const {},
          filtro: filtro,
          hoy: DateTime(2026, 11, 12),
        );

        // Assert
        expect(resultado.filas.map((f) => f.ticketId), ['T-N']);
        expect(resultado.resumen.entraron, 1);
        expect(resultado.pendientes.any((p) => p.ticketId == 'OT-1'), isFalse);
      });

      test('calcular: sin fecha excluido', () {
        // Arrange
        final tSinFecha = _ticket(id: 'T-SF', fecha: null);
        final filtro = FiltroReporte(
          desde: DateTime(2026, 11, 2),
          hasta: DateTime(2026, 11, 8, 23, 59, 59, 999),
        );
        final hoy = DateTime(2026, 11, 12);

        // Act
        final resultado = ReporteSemanalService.calcular(
          tickets: [tSinFecha],
          facturacion: const {},
          filtro: filtro,
          hoy: hoy,
        );

        // Assert
        expect(resultado.filas.length, equals(0));
      });

      test('calcular: filtro de equipo', () {
        // Arrange
        final tCaracol = _ticket(id: 'T-CAR', equipo: TipoEquipo.Caracol, fecha: DateTime(2026, 11, 5));
        final tContador = _ticket(id: 'T-CON', equipo: TipoEquipo.Contador, fecha: DateTime(2026, 11, 5));
        final facturacion = {
          'T-CAR': _facturacion(ticketId: 'T-CAR', ovSubtotal: 100.0),
          'T-CON': _facturacion(ticketId: 'T-CON', ovSubtotal: 200.0),
        };
        final filtro = FiltroReporte(
          desde: DateTime(2026, 11, 2),
          hasta: DateTime(2026, 11, 8, 23, 59, 59, 999),
          equipos: {TipoEquipo.Caracol},
        );
        final hoy = DateTime(2026, 11, 12);

        // Act
        final resultado = ReporteSemanalService.calcular(
          tickets: [tCaracol, tContador],
          facturacion: facturacion,
          filtro: filtro,
          hoy: hoy,
        );

        // Assert
        expect(resultado.filas.every((f) => f.equipo == TipoEquipo.Caracol), isTrue);
        expect(resultado.pasteles.every((p) => p.equipo == null || p.equipo == TipoEquipo.Caracol), isTrue);
        expect(resultado.pendientes.every((p) => p.equipo == TipoEquipo.Caracol), isTrue);
      });

      test('calcular: resumen', () {
        // Arrange
        final tA = _ticket(id: 'T-A', fecha: DateTime(2026, 11, 3));
        final tB = _ticket(id: 'T-B', fecha: DateTime(2026, 11, 4));
        final facturacion = {
          'T-A': _facturacion(
            ticketId: 'T-A',
            ovSubtotal: 250.0,
            facturaSubtotal: 250.0,
            estado: EstadoFacturacion.facturado,
          ),
          'T-B': _facturacion(
            ticketId: 'T-B',
            ovSubtotal: 100.0,
            facturaSubtotal: null,
            estado: EstadoFacturacion.conOvSinFacturar,
          ),
        };
        final filtro = FiltroReporte(
          desde: DateTime(2026, 11, 2),
          hasta: DateTime(2026, 11, 8, 23, 59, 59, 999),
        );
        final hoy = DateTime(2026, 11, 12);

        // Act
        final resultado = ReporteSemanalService.calcular(
          tickets: [tA, tB],
          facturacion: facturacion,
          filtro: filtro,
          hoy: hoy,
        );

        // Assert
        expect(resultado.resumen.entraron, equals(2));
        expect(resultado.resumen.conOv, equals(2));
        expect(resultado.resumen.facturados, equals(1));
        expect(resultado.resumen.montoOv, closeTo(350.0, 0.0001));
        expect(resultado.resumen.montoFacturado, closeTo(250.0, 0.0001));
        expect(resultado.resumen.porFacturar, closeTo(100.0, 0.0001));
      });

      test('calcular: diferencia y días', () {
        // Arrange
        final t = _ticket(id: 'T-1', fecha: DateTime(2026, 11, 5));
        final facturacion = {
          'T-1': _facturacion(
            ticketId: 'T-1',
            ovSubtotal: 250.0,
            ovFecha: DateTime(2026, 11, 6),
            facturaSubtotal: 240.0,
            facturaFecha: DateTime(2026, 11, 9),
            estado: EstadoFacturacion.facturado,
          ),
        };
        final filtro = FiltroReporte(
          desde: DateTime(2026, 11, 2),
          hasta: DateTime(2026, 11, 8, 23, 59, 59, 999),
        );
        final hoy = DateTime(2026, 11, 12);

        // Act
        final resultado = ReporteSemanalService.calcular(
          tickets: [t],
          facturacion: facturacion,
          filtro: filtro,
          hoy: hoy,
        );

        // Assert
        expect(resultado.filas.first.diferencia, closeTo(-10.0, 0.0001));
        expect(resultado.filas.first.diasOvAFactura, equals(3));
      });

      test('calcular: diferencia por equipo solo facturados', () {
        // Arrange
        final t1 = _ticket(id: 'T-1', equipo: TipoEquipo.Caracol, fecha: DateTime(2026, 11, 3));
        final t2 = _ticket(id: 'T-2', equipo: TipoEquipo.Caracol, fecha: DateTime(2026, 11, 4));
        final facturacion = {
          'T-1': _facturacion(
            ticketId: 'T-1',
            ovSubtotal: 1500.0,
            facturaSubtotal: 1400.0,
            estado: EstadoFacturacion.facturado,
          ),
          'T-2': _facturacion(
            ticketId: 'T-2',
            ovSubtotal: 400.0,
            facturaSubtotal: null,
            estado: EstadoFacturacion.conOvSinFacturar,
          ),
        };
        final filtro = FiltroReporte(
          desde: DateTime(2026, 11, 2),
          hasta: DateTime(2026, 11, 8, 23, 59, 59, 999),
        );
        final hoy = DateTime(2026, 11, 12);

        // Act
        final resultado = ReporteSemanalService.calcular(
          tickets: [t1, t2],
          facturacion: facturacion,
          filtro: filtro,
          hoy: hoy,
        );

        // Assert
        expect(resultado.porEquipo[TipoEquipo.Caracol]?.diferencia, closeTo(-100.0, 0.0001));
        expect(resultado.porEquipo[TipoEquipo.Caracol]?.porFacturar, closeTo(400.0, 0.0001));
      });

      test('calcular: sin documento de facturación', () {
        // Arrange
        final t = _ticket(id: 'T-SIN-FAC', fecha: DateTime(2026, 11, 5));
        final filtro = FiltroReporte(
          desde: DateTime(2026, 11, 2),
          hasta: DateTime(2026, 11, 8, 23, 59, 59, 999),
        );
        final hoy = DateTime(2026, 11, 12);

        // Act
        final resultado = ReporteSemanalService.calcular(
          tickets: [t],
          facturacion: const {},
          filtro: filtro,
          hoy: hoy,
        );

        // Assert
        expect(resultado.filas.first.estado, equals(EstadoFacturacion.sinProforma));
        expect(resultado.filas.first.ovSubtotal, isNull);
        expect(resultado.filas.first.facturaSubtotal, isNull);
      });

      test('calcular: pasteles por equipo', () {
        // Arrange
        final tCar1 = _ticket(id: 'T-C1', equipo: TipoEquipo.Caracol, fecha: DateTime(2026, 11, 3));
        final tCar2 = _ticket(id: 'T-C2', equipo: TipoEquipo.Caracol, fecha: DateTime(2026, 11, 4));
        final tCon = _ticket(id: 'T-CON', equipo: TipoEquipo.Contador, fecha: DateTime(2026, 11, 5));
        final filtro = FiltroReporte(
          desde: DateTime(2026, 11, 2),
          hasta: DateTime(2026, 11, 8, 23, 59, 59, 999),
        );
        final hoy = DateTime(2026, 11, 12);

        // Act
        final resultado = ReporteSemanalService.calcular(
          tickets: [tCar1, tCar2, tCon],
          facturacion: const {},
          filtro: filtro,
          hoy: hoy,
        );

        // Assert
        expect(resultado.pasteles.length, equals(3));
        final pastelCaracol = resultado.pasteles.firstWhere((p) => p.equipo == TipoEquipo.Caracol);
        expect(pastelCaracol.total, equals(2));
      });

      test('calcular: un solo equipo', () {
        // Arrange
        final tBom1 = _ticket(id: 'T-B1', equipo: TipoEquipo.BombaTransferencia, fecha: DateTime(2026, 11, 3));
        final tBom2 = _ticket(id: 'T-B2', equipo: TipoEquipo.BombaTransferencia, fecha: DateTime(2026, 11, 4));
        final filtro = FiltroReporte(
          desde: DateTime(2026, 11, 2),
          hasta: DateTime(2026, 11, 8, 23, 59, 59, 999),
        );
        final hoy = DateTime(2026, 11, 12);

        // Act
        final resultado = ReporteSemanalService.calcular(
          tickets: [tBom1, tBom2],
          facturacion: const {},
          filtro: filtro,
          hoy: hoy,
        );

        // Assert
        expect(resultado.pasteles.length, equals(1));
        expect(resultado.pasteles.first.equipo, equals(TipoEquipo.BombaTransferencia));
      });

      test('calcular: filtro de pastel solo detalle', () {
        // Arrange
        final tCar1 = _ticket(id: 'T-C1', equipo: TipoEquipo.Caracol, fecha: DateTime(2026, 11, 3));
        final tCar2 = _ticket(id: 'T-C2', equipo: TipoEquipo.Caracol, fecha: DateTime(2026, 11, 4));
        final facturacion = {
          'T-C1': _facturacion(ticketId: 'T-C1', ovSubtotal: 100.0, estado: EstadoFacturacion.conOvSinFacturar),
          'T-C2': _facturacion(ticketId: 'T-C2', ovSubtotal: 200.0, facturaSubtotal: 200.0, estado: EstadoFacturacion.facturado),
        };
        final filtro = FiltroReporte(
          desde: DateTime(2026, 11, 2),
          hasta: DateTime(2026, 11, 8, 23, 59, 59, 999),
          filtroPastel: (TipoEquipo.Caracol, EstadoFacturacion.conOvSinFacturar),
        );
        final hoy = DateTime(2026, 11, 12);

        // Act
        final resultado = ReporteSemanalService.calcular(
          tickets: [tCar1, tCar2],
          facturacion: facturacion,
          filtro: filtro,
          hoy: hoy,
        );

        // Assert
        expect(resultado.detalle.length, equals(1));
        expect(resultado.detalle.first.ticketId, equals('T-C1'));
        expect(resultado.resumen.entraron, equals(2));
      });

      test('calcular: pendientes fuera de rango', () {
        // Arrange
        final tAntiguo = _ticket(id: 'T-ANTIGUO', fecha: DateTime(2026, 10, 1));
        final facturacion = {
          'T-ANTIGUO': _facturacion(
            ticketId: 'T-ANTIGUO',
            ovSubtotal: 150.0,
            facturaSubtotal: null,
          ),
        };
        final filtro = FiltroReporte(
          desde: DateTime(2026, 11, 2),
          hasta: DateTime(2026, 11, 8, 23, 59, 59, 999),
        );
        final hoy = DateTime(2026, 11, 12);

        // Act
        final resultado = ReporteSemanalService.calcular(
          tickets: [tAntiguo],
          facturacion: facturacion,
          filtro: filtro,
          hoy: hoy,
        );

        // Assert
        expect(resultado.pendientes.any((p) => p.ticketId == 'T-ANTIGUO'), isTrue);
      });

      test('calcular: alerta y orden', () {
        // Arrange
        final hoy = DateTime(2026, 11, 12);
        final t38 = _ticket(id: 'T-38', fecha: DateTime(2026, 10, 1));
        final t12 = _ticket(id: 'T-12', fecha: DateTime(2026, 10, 2));
        final tSinFecha = _ticket(id: 'T-SF', fecha: DateTime(2026, 10, 3));
        final facturacion = {
          'T-38': _facturacion(ticketId: 'T-38', ovSubtotal: 100.0, ovFecha: hoy.subtract(const Duration(days: 38))),
          'T-12': _facturacion(ticketId: 'T-12', ovSubtotal: 100.0, ovFecha: hoy.subtract(const Duration(days: 12))),
          'T-SF': _facturacion(ticketId: 'T-SF', ovSubtotal: 100.0, ovFecha: null),
        };
        final filtro = FiltroReporte(
          desde: DateTime(2026, 11, 2),
          hasta: DateTime(2026, 11, 8, 23, 59, 59, 999),
        );

        // Act
        final resultado = ReporteSemanalService.calcular(
          tickets: [t12, t38, tSinFecha],
          facturacion: facturacion,
          filtro: filtro,
          hoy: hoy,
        );

        // Assert
        expect(resultado.pendientes.map((p) => p.diasSinFacturar).toList(), equals([38, 12, null]));
        expect(resultado.pendientes[0].alerta, isTrue);
        expect(resultado.pendientes[1].alerta, isFalse);
        expect(resultado.pendientes[2].alerta, isFalse);
      });

      test('T1: filtro por tipo de requerimiento', () {
        // Arrange
        final tReparacion = _ticket(id: 'T-REP', tipo: TipoRequerimiento.reparacion, fecha: DateTime(2026, 11, 5));
        final tVenta = _ticket(id: 'T-VEN', tipo: TipoRequerimiento.ventaRepuesto, fecha: DateTime(2026, 11, 5));
        final filtro = FiltroReporte(
          desde: DateTime(2026, 11, 2),
          hasta: DateTime(2026, 11, 8, 23, 59, 59, 999),
          tiposRequerimiento: const {TipoRequerimiento.reparacion},
        );
        final hoy = DateTime(2026, 11, 12);

        // Act
        final resultado = ReporteSemanalService.calcular(
          tickets: [tReparacion, tVenta],
          facturacion: const {},
          filtro: filtro,
          hoy: hoy,
        );

        // Assert
        expect(resultado.filas.length, equals(1));
        expect(resultado.filas.first.ticketId, equals('T-REP'));
      });

      test('T2: filtro por sede', () {
        // Arrange
        final tDuran = _ticket(id: 'T-DUR', sede: Sede.DURAN, fecha: DateTime(2026, 11, 5));
        final tGuabo = _ticket(id: 'T-GUA', sede: Sede.EL_GUABO, fecha: DateTime(2026, 11, 5));
        final filtro = FiltroReporte(
          desde: DateTime(2026, 11, 2),
          hasta: DateTime(2026, 11, 8, 23, 59, 59, 999),
          sedes: const {Sede.DURAN},
        );
        final hoy = DateTime(2026, 11, 12);

        // Act
        final resultado = ReporteSemanalService.calcular(
          tickets: [tDuran, tGuabo],
          facturacion: const {},
          filtro: filtro,
          hoy: hoy,
        );

        // Assert
        expect(resultado.filas.length, equals(1));
        expect(resultado.filas.first.ticketId, equals('T-DUR'));
      });

      test('T3: filtro por marca', () {
        // Arrange
        final tAquaspot = _ticket(id: 'T-AQ', marca: 'AQUASPOT', fecha: DateTime(2026, 11, 5));
        final tSeinmex = _ticket(id: 'T-SE', marca: 'SEINMEX', fecha: DateTime(2026, 11, 5));
        final filtro = FiltroReporte(
          desde: DateTime(2026, 11, 2),
          hasta: DateTime(2026, 11, 8, 23, 59, 59, 999),
          marcas: const {MarcaEquipo.seinmex},
        );
        final hoy = DateTime(2026, 11, 12);

        // Act
        final resultado = ReporteSemanalService.calcular(
          tickets: [tAquaspot, tSeinmex],
          facturacion: const {},
          filtro: filtro,
          hoy: hoy,
        );

        // Assert
        expect(resultado.filas.length, equals(1));
        expect(resultado.filas.first.ticketId, equals('T-SE'));
      });

      test('T4: filtros combinados vacíos incluyen todo', () {
        // Arrange
        final t1 = _ticket(id: 'T-1', tipo: TipoRequerimiento.reparacion, sede: Sede.DURAN, marca: 'AQUASPOT', fecha: DateTime(2026, 11, 5));
        final t2 = _ticket(id: 'T-2', tipo: TipoRequerimiento.ventaRepuesto, sede: Sede.EL_GUABO, marca: 'SEINMEX', fecha: DateTime(2026, 11, 6));
        final filtro = FiltroReporte(
          desde: DateTime(2026, 11, 2),
          hasta: DateTime(2026, 11, 8, 23, 59, 59, 999),
        );
        final hoy = DateTime(2026, 11, 12);

        // Act
        final resultado = ReporteSemanalService.calcular(
          tickets: [t1, t2],
          facturacion: const {},
          filtro: filtro,
          hoy: hoy,
        );

        // Assert
        expect(resultado.filas.length, equals(2));
      });

      test('T5: etiqueta de tipo amigable en vez del nombre crudo', () {
        // Arrange
        final t = _ticket(id: 'T-1', tipo: TipoRequerimiento.reparacion, fecha: DateTime(2026, 11, 5));
        final filtro = FiltroReporte(
          desde: DateTime(2026, 11, 2),
          hasta: DateTime(2026, 11, 8, 23, 59, 59, 999),
        );
        final hoy = DateTime(2026, 11, 12);

        // Act
        final resultado = ReporteSemanalService.calcular(
          tickets: [t],
          facturacion: const {},
          filtro: filtro,
          hoy: hoy,
        );

        // Assert
        expect(resultado.filas.first.tipo, equals('Reparación regular'));
      });

      test('T6: fecha de entrada en pendientes de facturar', () {
        // Arrange
        final fechaCreacion = DateTime(2026, 10, 20);
        final t = _ticket(id: 'T-PEND', fecha: fechaCreacion);
        final facturacion = {
          'T-PEND': _facturacion(ticketId: 'T-PEND', ovSubtotal: 150.0, facturaSubtotal: null),
        };
        final filtro = FiltroReporte(
          desde: DateTime(2026, 11, 2),
          hasta: DateTime(2026, 11, 8, 23, 59, 59, 999),
        );
        final hoy = DateTime(2026, 11, 12);

        // Act
        final resultado = ReporteSemanalService.calcular(
          tickets: [t],
          facturacion: facturacion,
          filtro: filtro,
          hoy: hoy,
        );

        // Assert
        final pendiente = resultado.pendientes.firstWhere((p) => p.ticketId == 'T-PEND');
        expect(pendiente.fechaEntrada, equals(fechaCreacion));
      });
    });
  });
}

TicketEntity _ticket({
  required String id,
  DateTime? fecha,
  TipoEquipo equipo = TipoEquipo.Caracol,
  EstadoTicket estado = EstadoTicket.creado,
  String clienteId = 'CLI-1',
  TipoRequerimiento tipo = TipoRequerimiento.reparacion,
  Sede sede = Sede.DURAN,
  String marca = 'NO ESPECIFICADA',
}) {
  return TicketEntity(
    id: id,
    estadoActual: estado,
    sede: sede,
    marca: marca,
    clienteId: clienteId,
    campamento: 'Camp',
    nombreContacto: 'Contacto',
    emailContacto: 'contacto@email.com',
    telefonoContacto: '0999999999',
    equipoDetalle: 'Detalle',
    accesoriosRecibidos: null,
    equipo: equipo,
    fallaReportada: 'Falla',
    numeroSerie: 'SERIE',
    historialEventos: fecha != null
        ? [
            EventoAuditoriaEntity(
              accion: 'CREACIÓN DE REQUERIMIENTO',
              usuarioNombre: 'Admin',
              usuarioRol: 'admin',
              timestamp: fecha,
            ),
          ]
        : const [],
    tipoRequerimiento: tipo,
    lugarAtencion: LugarAtencion.taller,
    esRegistroCompleto: true,
  );
}

FacturacionTicketEntity _facturacion({
  required String ticketId,
  List<String> ovNumeros = const ['OV-1'],
  DateTime? ovFecha,
  double? ovSubtotal,
  String? facturaNumero,
  DateTime? facturaFecha,
  double? facturaSubtotal,
  EstadoFacturacion estado = EstadoFacturacion.sinProforma,
}) {
  return FacturacionTicketEntity(
    ticketId: ticketId,
    ovNumeros: ovNumeros,
    ovFecha: ovFecha,
    ovSubtotal: ovSubtotal,
    facturaNumero: facturaNumero,
    facturaFecha: facturaFecha,
    facturaSubtotal: facturaSubtotal,
    estado: estado,
  );
}
