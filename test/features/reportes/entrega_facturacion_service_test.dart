// test/features/reportes/entrega_facturacion_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/proceso_auditoria.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/reportes/domain/services/entrega_facturacion_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evento_auditoria_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';

void main() {
  group('EntregaFacturacionService', () {
    group('calcular', () {
      test('calcular: guía y luego factura', () {
        // Arrange
        final hoy = DateTime(2026, 11, 25);
        final t = _ticket(
          eventos: [
            _evento(
              accion: 'FIN DE TRABAJO EN TALLER',
              timestamp: DateTime(2026, 11, 10),
              proceso: ProcesoAuditoria.taller,
              hito: HitoProceso.fin,
            ),
            _evento(
              accion: 'CARGA DE GUÍA DE REMISIÓN GR-001',
              timestamp: DateTime(2026, 11, 12),
              proceso: ProcesoAuditoria.entrega,
            ),
            _evento(
              accion: 'CARGA DE FACTURA FAC-001',
              timestamp: DateTime(2026, 11, 19),
              proceso: ProcesoAuditoria.entrega,
            ),
          ],
        );

        // Act
        final resultado = EntregaFacturacionService.calcular(t, hoy);

        // Assert
        expect(resultado.tiempoFacturacionDias, 2);
        expect(resultado.tiempoFacturacionEnCurso, false);
        expect(resultado.diasGuiaAFactura, 7);
        expect(resultado.diasFacturaAGuia, isNull);
        expect(resultado.estado, EstadoEntrega.completo);
      });

      test('calcular: solo guía', () {
        // Arrange
        final hoy = DateTime(2026, 11, 19);
        final t = _ticket(
          eventos: [
            _evento(
              accion: 'FIN DE TRABAJO EN TALLER',
              timestamp: DateTime(2026, 11, 10),
              proceso: ProcesoAuditoria.taller,
              hito: HitoProceso.fin,
            ),
            _evento(
              accion: 'CARGA DE GUÍA DE REMISIÓN GR-001',
              timestamp: DateTime(2026, 11, 12),
              proceso: ProcesoAuditoria.entrega,
            ),
          ],
        );

        // Act
        final resultado = EntregaFacturacionService.calcular(t, hoy);

        // Assert
        expect(resultado.estado, EstadoEntrega.faltaFactura);
        expect(resultado.diasEsperando, 7);
        expect(resultado.tiempoFacturacionDias, 2);
      });

      test('calcular: factura primero', () {
        // Arrange
        final hoy = DateTime(2026, 11, 20);
        final t = _ticket(
          eventos: [
            _evento(
              accion: 'FIN DE TRABAJO EN TALLER',
              timestamp: DateTime(2026, 11, 11),
              proceso: ProcesoAuditoria.taller,
              hito: HitoProceso.fin,
            ),
            _evento(
              accion: 'CARGA DE FACTURA FAC-001',
              timestamp: DateTime(2026, 11, 13),
              proceso: ProcesoAuditoria.entrega,
            ),
            _evento(
              accion: 'CARGA DE GUÍA DE REMISIÓN GR-001',
              timestamp: DateTime(2026, 11, 16),
              proceso: ProcesoAuditoria.entrega,
            ),
          ],
        );

        // Act
        final resultado = EntregaFacturacionService.calcular(t, hoy);

        // Assert
        expect(resultado.diasFacturaAGuia, 3);
        expect(resultado.diasGuiaAFactura, isNull);
        expect(resultado.tiempoFacturacionDias, 5);
        expect(resultado.estado, EstadoEntrega.completo);
      });

      test('calcular: solo factura', () {
        // Arrange
        final hoy = DateTime(2026, 11, 19);
        final t = _ticket(
          eventos: [
            _evento(
              accion: 'FIN DE TRABAJO EN TALLER',
              timestamp: DateTime(2026, 11, 11),
              proceso: ProcesoAuditoria.taller,
              hito: HitoProceso.fin,
            ),
            _evento(
              accion: 'CARGA DE FACTURA FAC-001',
              timestamp: DateTime(2026, 11, 13),
              proceso: ProcesoAuditoria.entrega,
            ),
          ],
        );

        // Act
        final resultado = EntregaFacturacionService.calcular(t, hoy);

        // Assert
        expect(resultado.estado, EstadoEntrega.faltaGuia);
        expect(resultado.diasEsperando, 6);
        expect(resultado.tiempoFacturacionDias, 8);
        expect(resultado.tiempoFacturacionEnCurso, true);
      });

      test('calcular: terminado sin guía ni factura', () {
        // Arrange
        final hoy = DateTime(2026, 11, 19);
        final t = _ticket(
          eventos: [
            _evento(
              accion: 'FIN DE TRABAJO EN TALLER',
              timestamp: DateTime(2026, 11, 11),
              proceso: ProcesoAuditoria.taller,
              hito: HitoProceso.fin,
            ),
          ],
        );

        // Act
        final resultado = EntregaFacturacionService.calcular(t, hoy);

        // Assert
        expect(resultado.estado, EstadoEntrega.sinGuiaNiFactura);
        expect(resultado.tiempoFacturacionDias, 8);
        expect(resultado.tiempoFacturacionEnCurso, true);
      });

      test('calcular: sin evento de taller', () {
        // Arrange
        final hoy = DateTime(2026, 11, 19);
        final t = _ticket(eventos: const []);

        // Act
        final resultado = EntregaFacturacionService.calcular(t, hoy);

        // Assert
        expect(resultado.tiempoFacturacionDias, isNull);
        expect(resultado.tiempoFacturacionEnCurso, false);
        expect(resultado.fechaTerminado, isNull);
        expect(resultado.fechaGuia, isNull);
        expect(resultado.fechaFactura, isNull);
        expect(resultado.estado, EstadoEntrega.sinGuiaNiFactura);
      });

      test('calcular: venta y anulado', () {
        // Arrange
        final hoy = DateTime(2026, 11, 19);
        final ticketVenta = _ticket(
          tipo: TipoRequerimiento.ventaRepuesto,
          eventos: [
            _evento(
              accion: 'CARGA DE GUÍA DE REMISIÓN (VENTA) GR-001',
              timestamp: DateTime(2026, 11, 12),
              proceso: ProcesoAuditoria.entrega,
            ),
            _evento(
              accion: 'CARGA DE FACTURA (VENTA) FAC-001',
              timestamp: DateTime(2026, 11, 13),
              proceso: ProcesoAuditoria.entrega,
            ),
          ],
        );
        final ticketAnulado = _ticket(
          estado: EstadoTicket.anulado,
          eventos: [
            _evento(
              accion: 'FIN DE TRABAJO EN TALLER',
              timestamp: DateTime(2026, 11, 10),
              proceso: ProcesoAuditoria.taller,
              hito: HitoProceso.fin,
            ),
          ],
        );

        // Act
        final resVenta = EntregaFacturacionService.calcular(ticketVenta, hoy);
        final resAnulado = EntregaFacturacionService.calcular(ticketAnulado, hoy);

        // Assert
        expect(resVenta.estado, EstadoEntrega.noAplica);
        expect(resVenta.tiempoFacturacionEnCurso, false);
        expect(resAnulado.estado, EstadoEntrega.noAplica);
        expect(resAnulado.tiempoFacturacionEnCurso, false);
      });

      test('calcular: primera carga', () {
        // Arrange
        final hoy = DateTime(2026, 11, 19);
        final t = _ticket(
          eventos: [
            _evento(
              accion: 'CARGA DE GUÍA DE REMISIÓN GR-001',
              timestamp: DateTime(2026, 11, 12),
              proceso: ProcesoAuditoria.entrega,
            ),
            _evento(
              accion: 'CARGA DE GUÍA DE REMISIÓN GR-002 CORREGIDA',
              timestamp: DateTime(2026, 11, 15),
              proceso: ProcesoAuditoria.entrega,
            ),
          ],
        );

        // Act
        final resultado = EntregaFacturacionService.calcular(t, hoy);

        // Assert
        expect(resultado.fechaGuia, DateTime(2026, 11, 12));
      });
    });
  });
}

TicketEntity _ticket({
  List<EventoAuditoriaEntity> eventos = const [],
  TipoRequerimiento tipo = TipoRequerimiento.reparacion,
  EstadoTicket estado = EstadoTicket.entrega,
}) =>
    TicketEntity(
      id: 'REQ-1',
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
      historialEventos: eventos,
      tipoRequerimiento: tipo,
      lugarAtencion: LugarAtencion.taller,
      esRegistroCompleto: true,
    );

EventoAuditoriaEntity _evento({
  required String accion,
  required DateTime timestamp,
  ProcesoAuditoria? proceso,
  HitoProceso? hito,
}) =>
    EventoAuditoriaEntity(
      accion: accion,
      usuarioNombre: 'Operador',
      usuarioRol: 'Técnico',
      timestamp: timestamp,
      proceso: proceso,
      hito: hito,
    );
