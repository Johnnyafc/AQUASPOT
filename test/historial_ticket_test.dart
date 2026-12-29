// test/historial_ticket_test.dart
//
// Historial de requerimientos: Venta de Repuesto muestra los repuestos que
// pidió el cliente; la OT de mantenimiento interno, los de su Evaluación
// Técnica. Nunca hay costos (solo código, descripción y cantidad). El
// resto de requerimientos no lista repuestos aquí.

import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/cambio_material_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evaluacion_tecnica_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/linea_repuesto_venta_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/repuesto_registrado_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/historial_ticket_service.dart';
import 'package:flutter_test/flutter_test.dart';

typedef H = HistorialTicketService;

TicketEntity _ticket({
  required TipoRequerimiento tipo,
  TipoEquipo equipo = TipoEquipo.Cosechadora,
  List<LineaRepuestoVentaEntity> lineas = const [],
  EvaluacionTecnicaEntity? evaluacion,
}) =>
    TicketEntity(
      id: 'REQ-1',
      estadoActual: EstadoTicket.finalizado,
      sede: Sede.NINGUNO,
      clienteId: 'Cliente',
      campamento: '',
      nombreContacto: 'Contacto',
      telefonoContacto: '',
      emailContacto: '',
      equipo: equipo,
      equipoDetalle: null,
      accesoriosRecibidos: null,
      numeroSerie: null,
      fallaReportada: '',
      historialEventos: const [],
      tipoRequerimiento: tipo,
      lugarAtencion: LugarAtencion.noAplica,
      esRegistroCompleto: true,
      lineasRepuestoVenta: lineas,
      evaluacionTecnica: evaluacion,
    );

const _repuestoConCosto = RepuestoRegistradoEntity(
  codigo: 'CR-100',
  descripcion: 'Rodamiento',
  unidad: 'UNIDAD',
  cantidad: 2,
  costoUnitario: 40,
  pvpUnitario: 80,
);

void main() {
  group('Venta de Repuesto', () {
    test('lista código, descripción y cantidad de cada línea', () {
      final t = _ticket(tipo: TipoRequerimiento.ventaRepuesto, lineas: const [
        LineaRepuestoVentaEntity(codigo: ' CR-1 ', descripcion: 'Cuchilla', unidad: 'UNIDAD', cantidad: 2),
        LineaRepuestoVentaEntity(codigo: 'CR-2', descripcion: 'Manguera', unidad: 'METRO', cantidad: 1.5),
      ]);
      final r = H.repuestosSolicitados(t);
      expect(r.length, 2);
      expect(r[0].codigo, 'CR-1');
      expect(r[0].descripcion, 'Cuchilla');
      expect(r[0].cantidad, '2 UNIDAD');
      expect(r[0].aviso, isNull);
      expect(r[0].lineaCorta, 'CR-1 · Cuchilla · 2 UNIDAD');
      expect(r[1].cantidad, '1.50 METRO');
    });

    test('repuesto por determinar: muestra la descripción del cliente', () {
      final t = _ticket(tipo: TipoRequerimiento.ventaRepuesto, lineas: const [
        LineaRepuestoVentaEntity(
          codigo: '',
          descripcion: '',
          unidad: 'UNIDAD',
          cantidad: 1,
          porDeterminar: true,
          descripcionCliente: 'Pieza del motor que suena',
        ),
      ]);
      final r = H.repuestosSolicitados(t).single;
      expect(r.codigo, H.porDeterminar);
      expect(r.descripcion, 'Pieza del motor que suena');
      expect(r.aviso, H.porDeterminar);
    });

    test('repuesto fuera del sistema: aviso hasta que Costos crea el código', () {
      const linea = LineaRepuestoVentaEntity(
        codigo: 'PROV-9',
        descripcion: 'Sello especial',
        unidad: 'UNIDAD',
        cantidad: 1,
        existeEnSistema: false,
      );
      final antes = H.repuestosSolicitados(_ticket(tipo: TipoRequerimiento.ventaRepuesto, lineas: const [linea])).single;
      expect(antes.codigo, 'PROV-9');
      expect(antes.aviso, H.sinCodigoEnSistema);

      final despues = H.repuestosSolicitados(_ticket(
        tipo: TipoRequerimiento.ventaRepuesto,
        lineas: [linea.copyWith(codigo: 'CR-777', codigoCreadoPorCostos: true)],
      )).single;
      expect(despues.codigo, 'CR-777');
      expect(despues.aviso, isNull);
    });

    test('sin líneas: no hay sección', () {
      expect(H.repuestosSolicitados(_ticket(tipo: TipoRequerimiento.ventaRepuesto)), isEmpty);
    });
  });

  group('OT de mantenimiento interno', () {
    test('lista los repuestos de la Evaluación Técnica, sin costos', () {
      final t = _ticket(
        tipo: TipoRequerimiento.mantenimientoInterno,
        evaluacion: const EvaluacionTecnicaEntity(urlsAdjuntosPdf: [], repuestosTaller: [
          _repuestoConCosto,
          RepuestoRegistradoEntity(codigo: '', descripcion: 'Filtro raro', cantidad: 1),
        ]),
      );
      final r = H.repuestosSolicitados(t);
      expect(r.length, 2);
      expect(r[0].lineaCorta, 'CR-100 · Rodamiento · 2 UNIDAD');
      expect(r[0].lineaCorta.contains('40'), isFalse, reason: 'nunca costos');
      expect(r[0].lineaCorta.contains('80'), isFalse, reason: 'nunca PVP');
      expect(r[1].codigo, H.sinCodigo);
    });

    test('sin Evaluación Técnica: no hay sección', () {
      expect(H.repuestosSolicitados(_ticket(tipo: TipoRequerimiento.mantenimientoInterno)), isEmpty);
    });
  });

  test('reparación y garantía (cualquier equipo): no listan repuestos en el Historial', () {
    const ev = EvaluacionTecnicaEntity(urlsAdjuntosPdf: [], repuestosTaller: [_repuestoConCosto]);
    for (final tipo in [TipoRequerimiento.reparacion, TipoRequerimiento.reclamoGarantia]) {
      for (final equipo in [TipoEquipo.Cosechadora, TipoEquipo.Contador, TipoEquipo.Caracol]) {
        expect(H.repuestosSolicitados(_ticket(tipo: tipo, equipo: equipo, evaluacion: ev)), isEmpty);
      }
    }
  });

  test('cambios de materiales: se quitan los cambios de precio (llevan costos)', () {
    CambioMaterialEntity cambio(String accion) => CambioMaterialEntity(
          fecha: DateTime(2026, 11, 26),
          usuarioNombre: 'Ana',
          usuarioRol: 'comercial',
          accion: accion,
          codigo: 'CR-100',
          descripcion: 'Rodamiento',
          unidad: 'UNIDAD',
          lista: CambioMaterialEntity.listaTaller,
          momento: CambioMaterialEntity.primeraCotizacion,
          detalle: accion == CambioMaterialEntity.cambioPrecio ? 'Costo 40.00 → 45.00 · PVP 80.00 → 90.00' : null,
        );
    final lista = [
      cambio(CambioMaterialEntity.agrego),
      cambio(CambioMaterialEntity.cambioPrecio),
      cambio(CambioMaterialEntity.cambioCantidad),
    ];
    final r = H.cambiosMaterialesSinCostos(lista);
    expect(r.map((c) => c.accion), [CambioMaterialEntity.agrego, CambioMaterialEntity.cambioCantidad]);
    expect(H.cambiosMaterialesSinCostos(const []), isEmpty);
  });

  test('tarjeta: hasta 3 repuestos y cuántos más hay', () {
    final lineas = [
      for (var i = 1; i <= 5; i++)
        LineaRepuestoVentaEntity(codigo: 'CR-$i', descripcion: 'R$i', unidad: 'UNIDAD', cantidad: 1),
    ];
    final (:visibles, :restantes) = H.paraTarjeta(_ticket(tipo: TipoRequerimiento.ventaRepuesto, lineas: lineas));
    expect(visibles.map((r) => r.codigo), ['CR-1', 'CR-2', 'CR-3']);
    expect(restantes, 2);

    final corto = H.paraTarjeta(_ticket(tipo: TipoRequerimiento.ventaRepuesto, lineas: lineas.take(2).toList()));
    expect(corto.visibles.length, 2);
    expect(corto.restantes, 0);
  });
}
