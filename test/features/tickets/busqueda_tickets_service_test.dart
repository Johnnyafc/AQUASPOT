// Buscador de las bandejas: en qué datos busca y cómo compara.
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/core/utils/texto_busqueda.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/mantenimiento_interno_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/busqueda_tickets_service.dart';
import 'package:flutter_test/flutter_test.dart';

TicketEntity _t(String id, {bool interno = false}) => TicketEntity(
      id: id,
      estadoActual: EstadoTicket.entrega,
      sede: Sede.DURAN,
      clienteId: 'Camaronera Ñandú',
      campamento: 'Taura',
      nombreContacto: 'José Pérez',
      emailContacto: 'x@x.com',
      telefonoContacto: '1',
      equipoDetalle: 'x',
      accesoriosRecibidos: const {},
      equipo: TipoEquipo.BombaTransferencia,
      fallaReportada: 'Fuga de aceite hidráulico',
      numeroSerie: 'AQ-778',
      marca: 'Aquaspot',
      codigoProyecto: 'PRY-55',
      historialEventos: const [],
      tipoRequerimiento: interno ? TipoRequerimiento.mantenimientoInterno : TipoRequerimiento.reparacion,
      lugarAtencion: LugarAtencion.taller,
      esRegistroCompleto: true,
      mantenimientoInterno: interno
          ? const MantenimientoInternoEntity(
              tipoMantenimiento: TipoMantenimiento.correctivo, tipoActivo: TipoActivoMantenimiento.vehiculo, placa: 'GSX-1234')
          : null,
    );

void main() {
  List<String> buscar(String q, {bool interno = false}) => TextoBusqueda.filtrar(
          [_t('REQ-00123', interno: interno), _t('REQ-00200', interno: interno)], q, BusquedaTicketsService.texto)
      .map((t) => t.id)
      .toList();

  test('número, cliente, contacto, serie, equipo, marca, falla y proyecto; sin mayúsculas ni tildes', () {
    expect(buscar('123'), ['REQ-00123']);
    for (final q in ['nandu', 'JOSE perez', 'aq-778', 'bomba transferencia', 'AQUASPOT', 'hidraulico fuga', 'pry-55', 'taura', '   ']) {
      expect(buscar(q), hasLength(2), reason: q);
    }
    expect(buscar('jose 200'), ['REQ-00200'], reason: 'todas las palabras');
    expect(buscar('jose cosechadora'), isEmpty);
  });

  test('mantenimiento interno: por placa, nunca por cliente, contacto, campamento ni proyecto', () {
    for (final q in ['gsx-1234', 'aceite', 'aq-778']) {
      expect(buscar(q, interno: true), hasLength(2), reason: q);
    }
    for (final q in ['nandu', 'perez', 'taura', 'pry-55']) {
      expect(buscar(q, interno: true), isEmpty, reason: q);
    }
    expect(BusquedaTicketsService.ayuda([_t('a', interno: true)]), isNot(contains('cliente')));
    expect(BusquedaTicketsService.ayuda([_t('a', interno: true), _t('b')]), contains('cliente'));
  });
}
