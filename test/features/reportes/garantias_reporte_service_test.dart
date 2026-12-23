// test/features/reportes/garantias_reporte_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/reportes/domain/entities/reporte_semanal_entity.dart';
import 'package:aquaspot_postventa/features/reportes/domain/services/garantias_reporte_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evento_auditoria_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';

void main() {
  group('GarantiasReporteService', () {
    group('tipoDe', () {
      test('tipoDe: tipos', () {
        // Arrange
        final tServicio = _ticket(
          tipo: TipoRequerimiento.reclamoGarantia,
          tipoGarantia: 'servicio',
        );
        final tMaquinaNueva = _ticket(
          tipo: TipoRequerimiento.reclamoGarantia,
          tipoGarantia: 'maquinaNueva',
        );
        final tPendiente = _ticket(
          tipo: TipoRequerimiento.reclamoGarantia,
          tipoGarantia: 'pendiente',
        );
        final tVacio = _ticket(
          tipo: TipoRequerimiento.reclamoGarantia,
          tipoGarantia: '',
        );
        final tReparacion = _ticket(
          tipo: TipoRequerimiento.reparacion,
          tipoGarantia: 'servicio',
        );

        // Act
        final resServicio = GarantiasReporteService.tipoDe(tServicio);
        final resMaquinaNueva = GarantiasReporteService.tipoDe(tMaquinaNueva);
        final resPendiente = GarantiasReporteService.tipoDe(tPendiente);
        final resVacio = GarantiasReporteService.tipoDe(tVacio);
        final resReparacion = GarantiasReporteService.tipoDe(tReparacion);

        // Assert
        expect(resServicio, TipoGarantiaReporte.servicio);
        expect(resMaquinaNueva, TipoGarantiaReporte.maquinaNueva);
        expect(resPendiente, isNull);
        expect(resVacio, isNull);
        expect(resReparacion, isNull);
      });
    });

    group('dictamenDe', () {
      test('dictamenDe: dictamen', () {
        // Arrange
        final tTrue = _ticket(esGarantia: true);
        final tFalse = _ticket(esGarantia: false);
        final tEventoAprobada = _ticket(
          eventos: [
            _evento(
              accion: 'GARANTÍA APROBADA POR SERVICIO TÉCNICO',
              timestamp: DateTime(2026, 11, 10),
            ),
          ],
        );
        final tEventoRechazada = _ticket(
          eventos: [
            _evento(
              accion: 'GARANTÍA RECHAZADA POR CLIENTE',
              timestamp: DateTime(2026, 11, 10),
            ),
          ],
        );
        final tNada = _ticket(
          esGarantia: null,
          responsableFacturacion: 'tallerInterno',
        );

        // Act
        final resTrue = GarantiasReporteService.dictamenDe(tTrue);
        final resFalse = GarantiasReporteService.dictamenDe(tFalse);
        final resEventoAprobada = GarantiasReporteService.dictamenDe(tEventoAprobada);
        final resEventoRechazada = GarantiasReporteService.dictamenDe(tEventoRechazada);
        final resNada = GarantiasReporteService.dictamenDe(tNada);

        // Assert
        expect(resTrue, DictamenGarantia.aprobada);
        // esGarantia false solo (sin evento) no es rechazo: el modelo lo lee así si falta el campo.
        expect(resFalse, DictamenGarantia.sinDictaminar);
        expect(resEventoAprobada, DictamenGarantia.aprobada);
        expect(resEventoRechazada, DictamenGarantia.rechazada);
        expect(resNada, DictamenGarantia.sinDictaminar);
      });
    });

    group('resumirPorEquipo', () {
      test('resumirPorEquipo: agrupación', () {
        // Arrange
        final filas = [
          _fila(
            ticketId: 'REQ-1',
            equipo: TipoEquipo.Caracol,
            tipoGarantia: TipoGarantiaReporte.servicio,
            dictamen: DictamenGarantia.aprobada,
          ),
          _fila(
            ticketId: 'REQ-2',
            equipo: TipoEquipo.Caracol,
            tipoGarantia: TipoGarantiaReporte.servicio,
            dictamen: DictamenGarantia.aprobada,
          ),
          _fila(
            ticketId: 'REQ-3',
            equipo: TipoEquipo.Caracol,
            tipoGarantia: TipoGarantiaReporte.servicio,
            dictamen: DictamenGarantia.rechazada,
          ),
          _fila(
            ticketId: 'REQ-4',
            equipo: TipoEquipo.Cosechadora,
            tipoGarantia: TipoGarantiaReporte.servicio,
            dictamen: DictamenGarantia.sinDictaminar,
          ),
          _fila(
            ticketId: 'REQ-5',
            equipo: TipoEquipo.Caracol,
            tipoGarantia: TipoGarantiaReporte.maquinaNueva,
            dictamen: DictamenGarantia.aprobada,
          ),
        ];

        // Act
        final resultado = GarantiasReporteService.resumirPorEquipo(
          filas,
          TipoGarantiaReporte.servicio,
        );

        // Assert
        expect(resultado.keys, containsAll([TipoEquipo.Caracol, TipoEquipo.Cosechadora]));
        expect(resultado.containsKey(TipoEquipo.BombaTransferencia), false);
        expect(resultado.containsKey(TipoEquipo.Contador), false);
        expect(resultado.containsKey(TipoEquipo.Otros), false);
        expect(resultado.length, 2);

        final caracol = resultado[TipoEquipo.Caracol]!;
        expect(caracol.entraron, 3);
        expect(caracol.aprobadas, 2);
        expect(caracol.rechazadas, 1);
        expect(caracol.sinDictaminar, 0);

        final cosechadora = resultado[TipoEquipo.Cosechadora]!;
        expect(cosechadora.entraron, 1);
        expect(cosechadora.aprobadas, 0);
        expect(cosechadora.rechazadas, 0);
        expect(cosechadora.sinDictaminar, 1);
      });

      test('resumirPorEquipo: reporte técnico', () {
        // Arrange
        final filas = [
          _fila(
            ticketId: 'REQ-1',
            equipo: TipoEquipo.Caracol,
            tipoGarantia: TipoGarantiaReporte.servicio,
            tieneInformeTecnico: true,
          ),
          _fila(
            ticketId: 'REQ-2',
            equipo: TipoEquipo.Caracol,
            tipoGarantia: TipoGarantiaReporte.servicio,
            tieneInformeTecnico: false,
          ),
        ];

        // Act
        final resultado = GarantiasReporteService.resumirPorEquipo(
          filas,
          TipoGarantiaReporte.servicio,
        );

        // Assert
        final caracol = resultado[TipoEquipo.Caracol]!;
        expect(caracol.conReporteTecnico, 1);
        expect(caracol.entraron, 2);
      });
    });
  });
}

TicketEntity _ticket({
  String? tipoGarantia,
  bool? esGarantia,
  String? responsableFacturacion,
  TipoRequerimiento tipo = TipoRequerimiento.reparacion,
  List<EventoAuditoriaEntity> eventos = const [],
}) =>
    TicketEntity(
      id: 'REQ-1',
      estadoActual: EstadoTicket.entrega,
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
      historialEventos: eventos,
      tipoRequerimiento: tipo,
      lugarAtencion: LugarAtencion.taller,
      esRegistroCompleto: true,
      tipoGarantia: tipoGarantia,
      esGarantia: esGarantia,
      responsableFacturacion: responsableFacturacion,
    );

EventoAuditoriaEntity _evento({
  required String accion,
  required DateTime timestamp,
}) =>
    EventoAuditoriaEntity(
      accion: accion,
      usuarioNombre: 'Operador',
      usuarioRol: 'Técnico',
      timestamp: timestamp,
    );

FilaReporteSemanal _fila({
  required String ticketId,
  required TipoEquipo equipo,
  TipoGarantiaReporte? tipoGarantia,
  DictamenGarantia dictamen = DictamenGarantia.sinDictaminar,
  bool tieneInformeTecnico = false,
}) =>
    FilaReporteSemanal(
      ticketId: ticketId,
      equipo: equipo,
      clienteId: 'c1',
      estadoActual: EstadoTicket.entrega,
      tipoGarantia: tipoGarantia,
      dictamen: dictamen,
      tieneInformeTecnico: tieneInformeTecnico,
    );
