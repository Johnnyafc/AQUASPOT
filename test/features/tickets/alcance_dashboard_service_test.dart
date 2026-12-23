// test/features/tickets/alcance_dashboard_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evento_auditoria_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/alcance_dashboard_service.dart';

void main() {
  group('AlcanceDashboardService', () {
    group('esReparacionRegular', () {
      test('esReparacionRegular: reparación entra', () {
        // Arrange
        final t = _ticket(TipoRequerimiento.reparacion);

        // Act
        final r = AlcanceDashboardService.esReparacionRegular(t);

        // Assert
        expect(r, isTrue);
      });

      test('esReparacionRegular: reclamo de garantía no entra', () {
        expect(AlcanceDashboardService.esReparacionRegular(_ticket(TipoRequerimiento.reclamoGarantia)), isFalse);
      });

      test('esReparacionRegular: venta de repuesto no entra', () {
        expect(AlcanceDashboardService.esReparacionRegular(_ticket(TipoRequerimiento.ventaRepuesto)), isFalse);
      });

      test('esReparacionRegular: mantenimiento interno no entra', () {
        expect(AlcanceDashboardService.esReparacionRegular(_ticket(TipoRequerimiento.mantenimientoInterno)), isFalse);
      });

      test('esReparacionRegular: reparación con dictamen de garantía en la auditoría sigue entrando', () {
        // Arrange: el criterio es el tipo, no los eventos.
        final t = _ticket(
          TipoRequerimiento.reparacion,
          eventos: [
            EventoAuditoriaEntity(
              accion: 'GARANTÍA RECHAZADA - PASA A FACTURACIÓN CLIENTE',
              usuarioNombre: 'u',
              usuarioRol: 'ADMIN',
              timestamp: DateTime(2026, 1, 1),
            ),
          ],
        );

        // Act
        final r = AlcanceDashboardService.esReparacionRegular(t);

        // Assert
        expect(r, isTrue);
      });
    });

    group('soloReparaciones', () {
      test('soloReparaciones: deja únicamente las reparaciones y conserva el orden', () {
        // Arrange
        final lista = [
          _ticket(TipoRequerimiento.reparacion, id: 'R1'),
          _ticket(TipoRequerimiento.reclamoGarantia, id: 'G1'),
          _ticket(TipoRequerimiento.ventaRepuesto, id: 'V1'),
          _ticket(TipoRequerimiento.reparacion, id: 'R2'),
          _ticket(TipoRequerimiento.mantenimientoInterno, id: 'M1'),
        ];

        // Act
        final r = AlcanceDashboardService.soloReparaciones(lista);

        // Assert
        expect(r.map((t) => t.id), ['R1', 'R2']);
      });

      test('soloReparaciones: lista vacía da lista vacía', () {
        expect(AlcanceDashboardService.soloReparaciones(const []), isEmpty);
      });
    });
  });
}

TicketEntity _ticket(
  TipoRequerimiento tipo, {
  String id = 'REQ-1',
  List<EventoAuditoriaEntity> eventos = const [],
}) {
  return TicketEntity(
    id: id,
    estadoActual: EstadoTicket.creado,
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
}
