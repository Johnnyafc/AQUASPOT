// test/features/tickets/nombre_equipo_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/mantenimiento_interno_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/fallas_por_parte_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/nombre_equipo_service.dart';

void main() {
  group('NombreEquipoService', () {
    group('deTicket', () {
      test('deTicket: mantenimiento interno por tipo', () {
        // Arrange
        final ticketVehiculo = _ticket(
          equipo: TipoEquipo.Otros,
          mantenimientoInterno: _mi(TipoActivoMantenimiento.vehiculo),
        );
        final ticketAire = _ticket(
          equipo: TipoEquipo.Otros,
          mantenimientoInterno: _mi(TipoActivoMantenimiento.aireAcondicionado),
        );
        final ticketHerramientas = _ticket(
          equipo: TipoEquipo.Otros,
          mantenimientoInterno: _mi(TipoActivoMantenimiento.herramientas),
        );
        final ticketBomba = _ticket(
          equipo: TipoEquipo.Otros,
          mantenimientoInterno: _mi(TipoActivoMantenimiento.bombaTransferencia),
        );

        // Act
        final resultadoVehiculo = NombreEquipoService.deTicket(ticketVehiculo);
        final resultadoAire = NombreEquipoService.deTicket(ticketAire);
        final resultadoHerramientas = NombreEquipoService.deTicket(ticketHerramientas);
        final resultadoBomba = NombreEquipoService.deTicket(ticketBomba);

        // Assert
        expect(resultadoVehiculo, 'Vehículo');
        expect(resultadoAire, 'Aire acondicionado');
        expect(resultadoHerramientas, 'Herramientas');
        expect(resultadoBomba, 'Bomba de transferencia');
      });

      test('deTicket: OT de equipos base', () {
        // Arrange
        final ticketCosechadora = _ticket(
          equipo: TipoEquipo.Otros,
          mantenimientoInterno: _mi(TipoActivoMantenimiento.cosechadora),
        );
        final ticketContador = _ticket(
          equipo: TipoEquipo.Otros,
          mantenimientoInterno: _mi(TipoActivoMantenimiento.contador),
        );
        final ticketCaracol = _ticket(
          equipo: TipoEquipo.Otros,
          mantenimientoInterno: _mi(TipoActivoMantenimiento.caracol),
        );

        // Act
        final resultadoCosechadora = NombreEquipoService.deTicket(ticketCosechadora);
        final resultadoContador = NombreEquipoService.deTicket(ticketContador);
        final resultadoCaracol = NombreEquipoService.deTicket(ticketCaracol);

        // Assert
        expect(resultadoCosechadora, 'Cosechadora');
        expect(resultadoContador, 'Contador');
        expect(resultadoCaracol, 'Caracol');
      });

      test('deTicket: ticket normal', () {
        // Arrange
        final ticketCaracol = _ticket(equipo: TipoEquipo.Caracol);
        final ticketCosechadora = _ticket(equipo: TipoEquipo.Cosechadora);
        final ticketContador = _ticket(equipo: TipoEquipo.Contador);
        final ticketBomba = _ticket(equipo: TipoEquipo.BombaTransferencia);
        final ticketOtros = _ticket(equipo: TipoEquipo.Otros);

        // Act
        final resultadoCaracol = NombreEquipoService.deTicket(ticketCaracol);
        final resultadoCosechadora = NombreEquipoService.deTicket(ticketCosechadora);
        final resultadoContador = NombreEquipoService.deTicket(ticketContador);
        final resultadoBomba = NombreEquipoService.deTicket(ticketBomba);
        final resultadoOtros = NombreEquipoService.deTicket(ticketOtros);

        // Assert
        expect(resultadoCaracol, 'Caracol');
        expect(resultadoCosechadora, 'Cosechadora');
        expect(resultadoContador, 'Contador');
        expect(resultadoBomba, 'Bomba de transferencia');
        expect(resultadoOtros, 'Otros');
      });
    });
  });

  group('FallasPorParteService', () {
    group('equiposDe', () {
      test('equiposDe: equipo nuevo solo con datos', () {
        // Arrange
        final fallasConVehiculo = [
          _falla(equipo: 'Vehículo'),
          _falla(equipo: 'Caracol'),
        ];
        final fallasSinVehiculo = [
          _falla(equipo: 'Caracol'),
        ];

        // Act
        final resultadoCon = FallasPorParteService.equiposDe(fallasConVehiculo);
        final resultadoSin = FallasPorParteService.equiposDe(fallasSinVehiculo);

        // Assert
        expect(resultadoCon, ['Cosechadora', 'Contador', 'Caracol', 'Vehículo']);
        expect(resultadoSin, ['Cosechadora', 'Contador', 'Caracol']);
        expect(resultadoSin, isNot(contains('Vehículo')));
      });
    });
  });
}

TicketEntity _ticket({
  required TipoEquipo equipo,
  MantenimientoInternoEntity? mantenimientoInterno,
}) =>
    TicketEntity(
      id: 'REQ-1',
      estadoActual: EstadoTicket.creado,
      sede: Sede.DURAN,
      clienteId: 'c1',
      campamento: 'Campamento',
      nombreContacto: 'Contacto',
      emailContacto: 'contacto@ejemplo.com',
      telefonoContacto: '0999999999',
      equipoDetalle: '',
      accesoriosRecibidos: const {},
      equipo: equipo,
      fallaReportada: 'Falla de prueba',
      numeroSerie: 'SN-001',
      historialEventos: const [],
      tipoRequerimiento: mantenimientoInterno != null
          ? TipoRequerimiento.mantenimientoInterno
          : TipoRequerimiento.reparacion,
      lugarAtencion: LugarAtencion.taller,
      esRegistroCompleto: true,
      mantenimientoInterno: mantenimientoInterno,
    );

MantenimientoInternoEntity _mi(TipoActivoMantenimiento tipoActivo) =>
    MantenimientoInternoEntity(
      tipoMantenimiento: TipoMantenimiento.correctivo,
      tipoActivo: tipoActivo,
    );

FallaParaParte _falla({
  required String equipo,
  String categoria = 'Mecánico',
  String parte = 'Motor',
  String falla = 'Falla de prueba',
  String ticketId = 'REQ-001',
}) =>
    FallaParaParte(
      categoria: categoria,
      parte: parte,
      falla: falla,
      ticketId: ticketId,
      equipo: equipo,
    );
