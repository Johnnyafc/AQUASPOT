import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/proceso_auditoria.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evento_auditoria_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/analisis_tiempos_dashboard_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/tiempos_por_proceso_service.dart';

typedef _S = AnalisisTiemposDashboardService;
const _p = ProcesoAuditoria.values;

DateTime _f(String s) => DateTime.parse(s);

EventoAuditoriaEntity _ev(String fecha, String accion,
        {ProcesoAuditoria? p, HitoProceso? h, List<ProcesoAuditoria> hab = const []}) =>
    EventoAuditoriaEntity(
        accion: accion, usuarioNombre: 'U', usuarioRol: 'R', timestamp: _f(fecha), proceso: p, hito: h, habilita: hab);

Map<String, PuntoEtapa> _puntos(EstadoTicket estado, List<EventoAuditoriaEntity> h, String ahora) => {
      for (final x in _S.puntosDe(ticketId: 'T', estado: estado, historial: h, ahora: _f(ahora))) x.etapa: x,
    };

PuntoEtapa _pt(double horas, {bool abierta = false, String etapa = 'Compras'}) =>
    PuntoEtapa(ticketId: 'T$horas', etapa: etapa, horas: horas, abierta: abierta);

final _crear = _ev('2026-10-01 08:00', 'CREACIÓN DE REQUERIMIENTO', p: ProcesoAuditoria.recepcion, h: HitoProceso.inicio);
final _acta = _ev('2026-10-02 08:00', 'RECEPCIÓN FÍSICA Y EMISIÓN DE ACTA',
    p: ProcesoAuditoria.recepcion, h: HitoProceso.fin, hab: [ProcesoAuditoria.evaluacion]);

void main() {
  test('Mediana: impar, par y vacía', () {
    expect(_S.mediana([9, 1, 5]), 5);
    expect(_S.mediana([4, 1, 10, 2]), 3);
    expect(_S.mediana([]), isNull);
  });

  group('Fuera de lo normal', () {
    test('Rojo solo si SUPERA el doble de la mediana de los cerrados', () {
      final e = _S.analizar([for (final h in [8.0, 9.0, 10.0, 11.0, 12.0]) _pt(h), _pt(500, abierta: true)]).single;
      expect(e.medianaHoras, 10, reason: 'lo que sigue abierto no mueve la mediana');
      expect(e.cerrados, 5);
      expect(e.esAtipico(_pt(20)), isFalse);
      expect(e.esAtipico(_pt(20.1)), isTrue);
      expect(e.esAtipico(_pt(500, abierta: true)), isTrue);
    });

    test('Con menos de 5 cerrados o mediana 0 no se marca nada', () {
      final pocos = _S.analizar([for (final h in [1.0, 2.0, 3.0, 900.0]) _pt(h)]).single;
      expect(pocos.comparable, isFalse);
      expect(pocos.esAtipico(_pt(900)), isFalse);
      final cero = _S.analizar([for (final h in [0.0, 0.0, 0.0, 1.0, 900.0]) _pt(h)]).single;
      expect(cero.esAtipico(_pt(900)), isFalse);
      expect(_S.analizar([_pt(5, abierta: true)]).single.medianaHoras, isNull);
    });

    test('Etapas en orden del flujo', () {
      expect(_S.analizar([_pt(1), _pt(1, etapa: 'Entrega'), _pt(1, etapa: 'Recepción')]).map((e) => e.etapa),
          ['Recepción', 'Compras', 'Entrega']);
    });

    test('Los nombres de las etapas son los de las etiquetas del dashboard', () {
      expect(_S.etapas.toSet(), _p.map((p) => p.etiquetaDashboard).nonNulls.toSet());
    });
  });

  group('Puntos de un ticket', () {
    test('Etapa cerrada: el mismo tiempo del servicio; la actual, lo que lleva', () {
      final x = _puntos(EstadoTicket.recepcionFisica, [_crear, _acta], '2026-10-12 08:00');
      expect(x['Recepción']!.horas, 24);
      expect(x['Recepción']!.abierta, isFalse);
      expect(x['Evaluación Técnica']!.dias, 10);
      expect(x['Evaluación Técnica']!.abierta, isTrue);
    });

    test('Recién creado: lleva desde la creación', () {
      final x = _puntos(EstadoTicket.creado, [_crear], '2026-10-03 08:00');
      expect(x['Recepción']!.dias, 2);
      expect(x['Recepción']!.abierta, isTrue);
    });

    test('Finalizado: sin etapa abierta e igual al servicio', () {
      final h = [
        _crear, _acta,
        _ev('2026-10-05 08:00', 'EVALUACIÓN TÉCNICA Y DOCUMENTAL REGISTRADA', p: ProcesoAuditoria.evaluacion, h: HitoProceso.fin),
      ];
      final x = _puntos(EstadoTicket.finalizado, h, '2026-12-01 08:00');
      final servicio = <String, double>{};
      for (final t in TiemposPorProcesoService.calcular(h)) {
        servicio[t.proceso] = (servicio[t.proceso] ?? 0) + t.horas;
      }
      expect({for (final p in x.values) p.etapa: p.horas}, servicio);
      expect(x.values.any((p) => p.abierta), isFalse);
    });

    test('En compras, con la orden ya emitida, lo que corre es la validación', () {
      final x = _puntos(EstadoTicket.compras, [
        _crear, _acta,
        _ev('2026-10-03 08:00', 'APROBACIÓN COMERCIAL', p: ProcesoAuditoria.aprobacionCliente, h: HitoProceso.fin, hab: [ProcesoAuditoria.compras]),
        _ev('2026-10-04 08:00', 'ÓRDENES DE COMPRA', p: ProcesoAuditoria.compras, h: HitoProceso.fin, hab: [ProcesoAuditoria.validacionBodega]),
      ], '2026-10-10 08:00');
      expect(x['Compras']!.dias, 1);
      expect(x['Compras']!.abierta, isFalse);
      expect(x['Validación Bodega']!.dias, 6);
      expect(x['Validación Bodega']!.abierta, isTrue);
    });

    test('Cambio forzado: la etapa cuenta desde ese cambio', () {
      final x = _puntos(EstadoTicket.comercial, [
        _crear, _acta,
        _ev('2026-10-08 08:00', 'ADMIN: CAMBIO FORZADO A "COMERCIAL" -- Motivo: x', p: ProcesoAuditoria.admin, hab: [ProcesoAuditoria.comercial]),
      ], '2026-10-10 08:00');
      expect(x['En cotización']!.dias, 2);
      expect(x.containsKey('Evaluación Técnica'), isFalse);
    });

    test('Ticket antiguo: sin marca de inicio no se inventa la etapa actual', () {
      final h = [_ev('2026-08-01 08:00', 'CREACIÓN DE REQUERIMIENTO'), _ev('2026-08-02 08:00', 'RECEPCIÓN FÍSICA Y EMISIÓN DE ACTA')];
      final x = _puntos(EstadoTicket.recepcionFisica, h, '2026-12-01 08:00');
      expect(x['Recepción']!.dias, 1);
      expect(x.containsKey('Evaluación Técnica'), isFalse);
    });

    test('Ticket antiguo con marca nueva: lleva desde esa marca', () {
      final h = [
        _ev('2026-08-01 08:00', 'CREACIÓN DE REQUERIMIENTO'),
        _ev('2026-08-02 08:00', 'RECEPCIÓN FÍSICA Y EMISIÓN DE ACTA', p: ProcesoAuditoria.recepcion, h: HitoProceso.fin, hab: [ProcesoAuditoria.evaluacion]),
      ];
      final x = _puntos(EstadoTicket.recepcionFisica, h, '2026-08-05 08:00');
      expect(x['Evaluación Técnica']!.dias, 3);
      expect(x['Evaluación Técnica']!.abierta, isTrue);
    });

    test('Anulado o con fecha futura: sin punto abierto', () {
      expect(_puntos(EstadoTicket.anulado, [_crear, _acta], '2026-10-12 08:00'), isEmpty);
      expect(_puntos(EstadoTicket.recepcionFisica, [_crear, _acta], '2026-10-01 20:00').values.any((p) => p.abierta), isFalse);
    });
  });

  group('Fecha de cierre', () {
    test('Lo registrado después de finalizar no la mueve', () {
      final h = [
        _crear,
        _ev('2026-10-20 08:00', 'CARGA DE FACTURA. Obs: x', p: ProcesoAuditoria.entrega, h: HitoProceso.fin),
        _ev('2026-11-15 08:00', 'CARGA DE GUÍA DE REMISIÓN. Obs: corregida', p: ProcesoAuditoria.entrega, h: HitoProceso.avance),
      ];
      expect(_S.fechaFin(EstadoTicket.finalizado, h), _f('2026-10-20 08:00'));
      expect(_S.fechaFin(EstadoTicket.entrega, h), isNull);
    });

    test('Finalizado en la revisión comercial o a la fuerza', () {
      expect(
          _S.fechaFin(EstadoTicket.finalizado, [
            _crear,
            _ev('2026-10-09 08:00', 'REVISIÓN COMERCIAL COMPLETADA Y GUIA CON FACTURACIÓN DETECTADA. TICKET FINALIZADO.', p: ProcesoAuditoria.revisionPagos, h: HitoProceso.fin),
            _ev('2026-10-30 08:00', 'Informe técnico adjuntado: a.pdf'),
          ]),
          _f('2026-10-09 08:00'));
      expect(
          _S.fechaFin(EstadoTicket.finalizado, [
            _crear,
            _ev('2026-10-11 08:00', 'ADMIN: CAMBIO FORZADO A "FINALIZADO" -- Motivo: x', p: ProcesoAuditoria.admin),
            _ev('2026-10-30 08:00', 'Informe técnico adjuntado: a.pdf'),
          ]),
          _f('2026-10-11 08:00'));
    });

    test('Antiguo: cuando se juntan revisión, guía y factura; si no, el último registro', () {
      final h = [
        _ev('2026-08-01 08:00', 'CREACIÓN DE REQUERIMIENTO'),
        _ev('2026-08-05 08:00', 'CARGA DE GUÍA DE REMISIÓN. Obs: x'),
        _ev('2026-08-07 08:00', 'REVISIÓN COMERCIAL COMPLETADA. EQUIPO TRANSFERIDO A DESPACHO LOGÍSTICO.'),
        _ev('2026-08-09 08:00', 'CARGA DE FACTURA. Obs: x'),
        _ev('2026-09-20 08:00', 'CARGA DE FACTURA. Obs: corregida'),
      ];
      expect(_S.fechaFin(EstadoTicket.finalizado, h), _f('2026-08-09 08:00'));
      expect(_S.fechaFin(EstadoTicket.finalizado, h.sublist(0, 2)), _f('2026-08-05 08:00'));
    });

    test('Anulado: su anulación', () {
      expect(
          _S.fechaFin(EstadoTicket.anulado, [
            _crear,
            _ev('2026-10-03 08:00', 'ANULACIÓN DE TICKET', p: ProcesoAuditoria.otro, h: HitoProceso.fin),
            _ev('2026-10-09 08:00', 'OTRO REGISTRO', p: ProcesoAuditoria.otro),
          ]),
          _f('2026-10-03 08:00'));
    });
  });

  group('De la orden de venta a la entrega', () {
    final ov = _ev('2026-10-05 08:00', 'APROBACIÓN COMERCIAL - Órdenes anexadas', p: ProcesoAuditoria.aprobacionCliente, h: HitoProceso.fin);
    final modificar = _ev('2026-10-03 08:00', 'SOLICITUD DE MODIFICACIÓN: PRECIO', p: ProcesoAuditoria.aprobacionCliente, h: HitoProceso.fin);
    final trabajo = _ev('2026-10-12 08:00', 'CIERRE DE TRABAJO', p: ProcesoAuditoria.taller, h: HitoProceso.fin);
    final guia = _ev('2026-10-15 08:00', 'CARGA DE GUÍA DE REMISIÓN. Obs: x', p: ProcesoAuditoria.entrega, h: HitoProceso.avance);
    final factura = _ev('2026-10-25 08:00', 'CARGA DE FACTURA. Obs: x', p: ProcesoAuditoria.entrega, h: HitoProceso.fin);

    test('La aprobación es la orden de venta, no pedir cambios en la proforma', () {
      expect(_S.fechaAprobacionOV(EstadoTicket.compras, [_crear, modificar, ov]), _f('2026-10-05 08:00'));
      expect(_S.fechaAprobacionOV(EstadoTicket.costos, [_crear, modificar]), isNull);
    });

    test('Ticket antiguo sin marcas: se reconoce por el texto', () {
      expect(_S.fechaAprobacionOV(EstadoTicket.entrega, [_ev('2026-08-03 08:00', 'APROBACIÓN COMERCIAL - Órdenes anexadas')]),
          _f('2026-08-03 08:00'));
    });

    test('Si regresó a Comercial, todavía no está aprobado', () {
      expect(_S.fechaAprobacionOV(EstadoTicket.comercial, [_crear, ov]), isNull);
    });

    test('La entrega es la guía, aunque la factura llegue después', () {
      expect(_S.fechaEntrega(EstadoTicket.finalizado, [_crear, ov, trabajo, guia, factura]), _f('2026-10-15 08:00'));
      expect(_S.fechaEntrega(EstadoTicket.entrega, [_crear, ov, trabajo, guia]), _f('2026-10-15 08:00'));
      expect(_S.fechaEntrega(EstadoTicket.entrega, [_crear, ov, trabajo]), isNull);
    });

    test('Guía subida antes de tiempo: no hay entrega hasta terminar el trabajo', () {
      final temprana = _ev('2026-10-07 08:00', 'CARGA DE GUÍA DE REMISIÓN. Obs: x', p: ProcesoAuditoria.entrega, h: HitoProceso.avance);
      expect(_S.fechaEntrega(EstadoTicket.procesoTrabajo, [_crear, ov, temprana]), isNull);
      expect(_S.fechaEntrega(EstadoTicket.entrega, [_crear, ov, temprana, trabajo]), _f('2026-10-12 08:00'));
    });

    test('Sin guía registrada (campo): la finalización', () {
      expect(_S.fechaEntrega(EstadoTicket.finalizado, [_crear, ov, trabajo, factura]), _f('2026-10-25 08:00'));
    });

    test('Antiguo sin marcas: la guía temprana tampoco adelanta la entrega', () {
      final h = [
        _ev('2026-08-03 08:00', 'APROBACIÓN COMERCIAL - Órdenes anexadas'),
        _ev('2026-08-04 08:00', 'CARGA DE GUÍA DE REMISIÓN. Obs: x'),
        _ev('2026-08-20 08:00', 'EVIDENCIA DE TRABAJO REGISTRADA. TÉCNICO: X. EQUIPO LISTO.'),
      ];
      expect(_S.fechaEntrega(EstadoTicket.entrega, h), _f('2026-08-20 08:00'));
    });

    test('Regresado a Comercial y aprobado otra vez: cuenta la nueva aprobación', () {
      final regreso = _ev('2026-10-08 08:00', 'ADMIN: CAMBIO FORZADO A "COMERCIAL" -- Motivo: x', p: ProcesoAuditoria.admin, h: HitoProceso.fin);
      final otra = _ev('2026-10-20 08:00', 'APROBACIÓN COMERCIAL - Órdenes anexadas', p: ProcesoAuditoria.aprobacionCliente, h: HitoProceso.fin);
      expect(_S.fechaAprobacionOV(EstadoTicket.compras, [ov, regreso, otra]), _f('2026-10-20 08:00'));
      expect(_S.fechaAprobacionOV(EstadoTicket.compras, [ov, otra]), _f('2026-10-05 08:00'));
      expect(_S.fechaAprobacionOV(EstadoTicket.compras, [ov, regreso]), _f('2026-10-05 08:00'));
    });

    test('Entrega anterior a la aprobación: no entra en la mediana', () {
      expect(_S.diasParaEntregar([CicloTicket(aprobacion: _f('2026-10-05'), fin: _f('2026-10-01'), entregado: true)]), isEmpty);
    });
  });

  group('Por mes', () {
    final ciclos = [
      CicloTicket(aprobacion: _f('2026-08-01'), fin: _f('2026-08-11'), entregado: true),
      CicloTicket(aprobacion: _f('2026-08-01'), fin: _f('2026-08-31'), entregado: true),
      CicloTicket(aprobacion: _f('2026-08-10'), fin: _f('2026-08-30'), entregado: true),
      CicloTicket(aprobacion: _f('2026-08-20'), fin: _f('2026-10-20'), entregado: true),
      CicloTicket(aprobacion: _f('2026-08-20'), fin: _f('2026-09-05')), // anulado
      CicloTicket(aprobacion: _f('2026-09-15')), // abierto
    ];

    test('Días hasta la entrega: mediana por mes; sin entregas = sin dato', () {
      final x = _S.diasParaEntregar(ciclos);
      expect(x.map((m) => m.mes.month), [8, 9, 10]);
      expect(x.map((m) => m.valor), [20, null, 61]);
      expect(x.map((m) => m.tickets), [3, 0, 1]);
      expect(_S.diasParaEntregar(const []), isEmpty);
    });

    test('Por entregar al cierre: el anulado cuenta hasta su anulación; el último mes, hasta hoy', () {
      final x = _S.porEntregarAlCierre(ciclos, _f('2026-11-10'));
      expect(x.map((m) => m.mes.month), [8, 9, 10, 11]);
      expect(x.map((m) => m.tickets), [2, 2, 1, 1]);
    });

    test('Pendientes = los del mes anterior + aprobados - entregados o anulados', () {
      final azar = Random(7);
      final inicio = _f('2026-01-01'), hoy = _f('2026-12-20');
      final lista = [
        for (var i = 0; i < 500; i++)
          () {
            final a = inicio.add(Duration(hours: azar.nextInt(353 * 24)));
            final f = a.add(Duration(hours: azar.nextInt(90 * 24)));
            final sale = f.isBefore(hoy);
            return CicloTicket(aprobacion: a, fin: sale ? f : null, entregado: sale && azar.nextInt(5) > 0);
          }(),
      ];
      bool en(DateTime? f, DateTime mes) => f != null && f.year == mes.year && f.month == mes.month;
      var pendientes = 0;
      for (final m in _S.porEntregarAlCierre(lista, hoy)) {
        pendientes += lista.where((c) => en(c.aprobacion, m.mes)).length - lista.where((c) => en(c.fin, m.mes)).length;
        expect(m.tickets, pendientes, reason: '${m.mes}');
      }
      expect(pendientes, lista.where((c) => c.fin == null).length);
      for (final m in _S.diasParaEntregar(lista)) {
        final dias = [for (final c in lista) if (c.entregado && en(c.fin, m.mes)) c.fin!.difference(c.aprobacion).inHours / 24]..sort();
        expect(m.tickets, dias.length);
        final n = dias.length;
        expect(m.valor, closeTo(n.isOdd ? dias[n ~/ 2] : (dias[n ~/ 2 - 1] + dias[n ~/ 2]) / 2, 1e-6));
      }
    });

    test('Entregado justo a la medianoche del 1: aún por entregar al cierre del mes anterior', () {
      final x = _S.porEntregarAlCierre(
          [CicloTicket(aprobacion: _f('2026-12-30'), fin: _f('2027-01-01'), entregado: true)], _f('2027-01-02'));
      expect(x.map((m) => m.tickets), [1, 0]);
    });
  });
}
