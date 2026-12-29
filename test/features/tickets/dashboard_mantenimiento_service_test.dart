// test/features/tickets/dashboard_mantenimiento_service_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/proceso_auditoria.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/actividad_registrada_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evaluacion_tecnica_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evento_auditoria_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/item_despacho_bodega_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/mantenimiento_interno_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/dashboard_mantenimiento_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/periodo_dashboard_service.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/dashboard_mantenimiento_cubit.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/pages/dashboard_mantenimiento_page.dart';

final _ahora = DateTime(2026, 12, 20, 12);

void main() {
  DatosDashboardMantenimiento calc(List<TicketEntity> l,
          {TipoActivoMantenimiento? tipo, PeriodoDashboard periodo = PeriodoDashboard.doce}) =>
      DashboardMantenimientoService.calcular(l, tipo: tipo, periodo: periodo, ahora: _ahora);

  group('tiempos', () {
    test('reparación: de crear a finalizar, solo correctivas terminadas', () {
      final d = calc([
        _ot('1', creada: DateTime(2026, 11, 1), fin: DateTime(2026, 11, 5)),
        _ot('2', creada: DateTime(2026, 11, 1), fin: DateTime(2026, 11, 3)),
        _ot('3', creada: DateTime(2026, 11, 1), fin: DateTime(2026, 11, 30), preventivo: true),
        _ot('4', creada: DateTime(2026, 11, 1)),
      ]);
      expect(d.diasReparacion, 3);
      expect(d.reparacionesMedidas, 2);
      expect(d.abiertas.map((o) => o.id), ['4']);
      expect(d.porcentajeCorrectivas, 75);
    });

    test('reparación: un registro posterior al cierre no la alarga', () {
      final d = calc([
        _ot('1', creada: DateTime(2026, 11, 1), fin: DateTime(2026, 11, 3), extra: [
          _ev('TALLER: NOTA POSTERIOR', DateTime(2026, 12, 1), ProcesoAuditoria.otro),
        ]),
      ]);
      expect(d.diasReparacion, 2);
    });

    test('entre fallas: consecutivas de la misma máquina, sin serie no cuenta', () {
      final d = calc([
        _ot('1', serie: 'cos-01 ', creada: DateTime(2026, 9, 1)),
        _ot('2', serie: 'COS-01', creada: DateTime(2026, 9, 11)),
        _ot('3', serie: 'COS-01', creada: DateTime(2026, 10, 1)),
        _ot('4', serie: 'COS-02', creada: DateTime(2026, 9, 5)),
        _ot('5', serie: null, creada: DateTime(2026, 9, 1)),
        _ot('6', serie: 'NO ESPECIFICADA', creada: DateTime(2026, 9, 30)),
        _ot('7', serie: 'COS-01', creada: DateTime(2026, 9, 5), preventivo: true),
      ]);
      expect(d.diasEntreFallas, 15);
      expect(d.intervalosMedidos, 2);
      expect(d.correctivasSinSerie, 2);
      expect(d.queFallan.map((m) => (m.serie, m.correctivas)), [('COS-01', 3), ('COS-02', 1)]);
    });

    test('entre fallas: la misma serie en otro tipo es otra máquina', () {
      final d = calc([
        _ot('1', serie: '1', creada: DateTime(2026, 9, 1)),
        _ot('2', serie: '1', creada: DateTime(2026, 9, 11), tipo: TipoActivoMantenimiento.contador),
      ]);
      expect(d.diasEntreFallas, isNull);
      expect(d.maquinas, hasLength(2));
    });
  });

  test('anuladas: fuera de todo', () {
    final d = calc([
      _ot('1', creada: DateTime(2026, 9, 1), estado: EstadoTicket.anulado, actividades: [('A1', 'Sello')], items: [_item('R1', 1)]),
    ]);
    expect(d.total, 0);
    expect(d.maquinas, isEmpty);
    expect(d.actividades, isEmpty);
    expect(d.repuestos, isEmpty);
    expect(d.porMes, isEmpty);
    expect(d.porcentajeCorrectivas, isNull);
  });

  test('actividades: por código y, sin código, por nombre normalizado; una vez por orden', () {
    final d = calc([
      _ot('1', creada: DateTime(2026, 9, 1), actividades: [('A1', 'Cambio de sello'), ('A1', 'Cambio de sello'), ('', 'Limpieza  General')]),
      _ot('2', creada: DateTime(2026, 9, 2), actividades: [('a1', 'Sello (otro nombre)'), ('', 'limpieza general')]),
      _ot('3', creada: DateTime(2026, 9, 2), preventivo: true, actividades: [('A1', 'Cambio de sello')]),
    ]);
    expect(d.actividades.map((a) => (a.nombre, a.veces)), [('Cambio de sello', 2), ('Limpieza  General', 2)]);
  });

  test('repuestos: despachado si existe, si no solicitado; cuenta las órdenes en que faltó', () {
    final d = calc([
      _ot('1', creada: DateTime(2026, 9, 1), items: [_item('R1', 5, stock: 0, despachada: 3)]),
      _ot('2', creada: DateTime(2026, 9, 1), items: [_item('R1', 2, stock: 10), _item('', 1, stock: 0, nombre: 'Tornillo')]),
      // Compras lo recibió: el stock guardado ya se actualizó, pero faltaba.
      _ot('3', creada: DateTime(2026, 9, 1), items: [_item('R1', 1, stock: 4, despachada: 1, validado: DateTime(2026, 9, 3))]),
      // Despacho parcial: había 5, se entregaron 3 y quedan 2. No faltó.
      _ot('4', creada: DateTime(2026, 9, 1), items: [_item('R2', 5, stock: 2, despachada: 3)]),
    ]);
    expect(d.repuestos.map((r) => (r.nombre, r.usados, r.vecesQueFalto)), [('Rep R1', 6, 2), ('Rep R2', 3, 0), ('Tornillo', 1, 1)]);
  });

  test('horas hombre: suma las de la evaluación; sin evaluación es null, no cero', () {
    final d = calc([
      _ot('1', serie: 'A', creada: DateTime(2026, 9, 1), horas: 2.5),
      _ot('2', serie: 'A', creada: DateTime(2026, 9, 2), horas: 1),
      _ot('3', serie: 'B', creada: DateTime(2026, 9, 2)),
    ]);
    expect(d.maquinas.map((m) => (m.serie, m.horasHombre)), [('A', 3.5), ('B', null)]);
  });

  test('etapas: solo órdenes terminadas', () {
    final d = calc([
      _ot('1', creada: DateTime(2026, 11, 1), fin: DateTime(2026, 11, 5), evaluada: DateTime(2026, 11, 2)),
      _ot('2', creada: DateTime(2026, 11, 1), evaluada: DateTime(2026, 11, 20)),
    ]);
    expect(d.etapas.map((e) => (e.etapa, e.dias)), [('Evaluación Técnica', 1), ('Proceso de Trabajo', 3)]);
  });

  test('periodo: el mes actual cuenta como uno; los meses sin órdenes salen vacíos', () {
    final l = [_ot('1', creada: DateTime(2026, 10, 1)), _ot('2', creada: DateTime(2026, 9, 30)), _ot('3', creada: DateTime(2025, 1, 5), preventivo: true)];
    final tres = calc(l, periodo: PeriodoDashboard.tres);
    expect(tres.total, 1);
    expect(tres.porMes.map((m) => (m.mes.month, m.primero, m.segundo)), [(10, 1, 0), (11, 0, 0), (12, 0, 0)]);
    expect(calc(l).total, 2);
    final todo = calc(l, periodo: PeriodoDashboard.todo);
    expect(todo.total, 3);
    expect(todo.porMes.length, 24);
  });

  test('cubit: filtra por tipo y conserva el periodo elegido', () {
    final cubit = DashboardMantenimientoCubit([
      _ot('1', creada: DateTime(2026, 12, 1)),
      _ot('2', creada: DateTime(2026, 12, 1), tipo: TipoActivoMantenimiento.vehiculo, placa: 'GSA-1234'),
    ], ahora: _ahora);
    expect(cubit.state.datos.total, 2);
    cubit.elegirPeriodo(PeriodoDashboard.tres);
    cubit.elegirTipo(TipoActivoMantenimiento.vehiculo);
    expect(cubit.state.periodo, PeriodoDashboard.tres);
    expect(cubit.state.datos.maquinas.single.serie, 'GSA-1234');
    cubit.elegirTipo(null);
    expect(cubit.state.datos.total, 2);
    cubit.close();
  });

  test('cubit: filtra por máquina; se conserva al cambiar el periodo y se suelta si no es del tipo', () {
    final cubit = DashboardMantenimientoCubit([
      _ot('1', serie: 'AQ4', creada: DateTime(2026, 1, 1), fin: DateTime(2026, 1, 3)),
      _ot('2', serie: 'aq4 ', creada: DateTime(2026, 1, 11), fin: DateTime(2026, 1, 15)),
      _ot('3', serie: 'AQ12', creada: DateTime(2026, 12, 1), fin: DateTime(2026, 12, 11)),
      _ot('4', serie: 'AQ4', creada: DateTime(2026, 12, 1), tipo: TipoActivoMantenimiento.contador),
      _ot('5', serie: null, creada: DateTime(2026, 12, 1)),
      _ot('6', serie: 'AQ9', creada: DateTime(2026, 12, 1), estado: EstadoTicket.anulado),
    ], ahora: _ahora);
    expect(cubit.state.maquinas.map((m) => (m.serie, m.tipo)), [
      ('AQ12', TipoActivoMantenimiento.cosechadora.etiqueta),
      ('AQ4', TipoActivoMantenimiento.contador.etiqueta),
      ('AQ4', TipoActivoMantenimiento.cosechadora.etiqueta),
    ]);
    final aq4 = cubit.state.maquinas.last.clave;
    cubit.elegirMaquina(aq4);
    expect((cubit.state.datos.total, cubit.state.datos.diasReparacion, cubit.state.datos.diasEntreFallas), (2, 3, 10));
    cubit.elegirPeriodo(PeriodoDashboard.tres);
    expect((cubit.state.maquina, cubit.state.datos.total), (aq4, 0));
    cubit.elegirTipo(TipoActivoMantenimiento.cosechadora);
    expect(cubit.state.maquina, aq4);
    cubit.elegirTipo(TipoActivoMantenimiento.contador);
    expect((cubit.state.maquina, cubit.state.datos.total), (null, 1));
    cubit.close();
  });

  for (final ancho in [360.0, 1280.0]) {
    testWidgets('página: con una máquina elegida no repite lo que dice el filtro ($ancho px)', (tester) async {
      tester.view.physicalSize = Size(ancho, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final hoy = DateTime.now();
      await tester.pumpWidget(MaterialApp(
        home: DashboardMantenimientoPage(tickets: [
          _ot('OT-1', serie: 'AQ4', creada: hoy, horas: 5),
          _ot('OT-2', serie: 'AQ12', creada: hoy),
        ]),
      ));
      Future<void> elegir(String filtro, String opcion) async {
        await tester.tap(find.text(filtro));
        await tester.pumpAndSettle();
        await tester.tap(find.text(opcion).last);
        await tester.pumpAndSettle();
      }

      expect(find.text('Detalle por máquina'), findsOneWidget);
      expect(find.text('OT-2'), findsOneWidget);
      await elegir('Máquina (serie o placa)', 'AQ4 · ${TipoActivoMantenimiento.cosechadora.etiqueta}');
      expect(find.text('Detalle por máquina'), findsNothing);
      expect(find.text('¿Qué máquina falla más?'), findsNothing);
      expect(find.text('Máquina'), findsNothing);
      expect(find.text('OT-1'), findsOneWidget);
      expect(find.text('OT-2'), findsNothing);
      expect(find.textContaining('5 horas hombre'), findsOneWidget);
      await elegir('Tipo de máquina', TipoActivoMantenimiento.contador.etiqueta);
      expect(find.text('Detalle por máquina'), findsOneWidget);
      expect(find.text('OT-1'), findsNothing);
      await elegir('Tipo de máquina', TipoActivoMantenimiento.cosechadora.etiqueta);
      expect(find.text('OT-2'), findsOneWidget);
      expect(find.text('Tipo'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}

EventoAuditoriaEntity _ev(String accion, DateTime f, ProcesoAuditoria p,
        {HitoProceso hito = HitoProceso.fin, List<ProcesoAuditoria> habilita = const []}) =>
    EventoAuditoriaEntity(accion: accion, usuarioNombre: 'u', usuarioRol: 'ADMIN', timestamp: f, proceso: p, hito: hito, habilita: habilita);

ItemDespachoBodegaEntity _item(String codigo, double cantidad, {double stock = 0, double despachada = 0, String? nombre, DateTime? validado}) =>
    ItemDespachoBodegaEntity(
      codigo: codigo,
      descripcion: nombre ?? 'Rep $codigo',
      unidad: 'UNIDAD',
      cantidadSolicitada: cantidad,
      stockDisponibleAlEvaluar: stock,
      cantidadDespachada: despachada,
      fechaValidadoCompras: validado,
    );

TicketEntity _ot(
  String id, {
  required DateTime creada,
  DateTime? evaluada,
  DateTime? fin,
  String? serie = 'COS-01',
  String? placa,
  bool preventivo = false,
  TipoActivoMantenimiento tipo = TipoActivoMantenimiento.cosechadora,
  EstadoTicket? estado,
  List<(String, String)> actividades = const [],
  double? horas,
  List<ItemDespachoBodegaEntity> items = const [],
  List<EventoAuditoriaEntity> extra = const [],
}) =>
    TicketEntity(
      id: id,
      estadoActual: estado ?? (fin != null ? EstadoTicket.finalizado : EstadoTicket.recepcionFisica),
      sede: Sede.NINGUNO,
      clienteId: 'AQUASPOT (interno)',
      campamento: '',
      nombreContacto: '',
      emailContacto: '',
      telefonoContacto: '',
      equipoDetalle: 'x',
      accesoriosRecibidos: null,
      equipo: TipoEquipo.Cosechadora,
      fallaReportada: 'x',
      numeroSerie: placa == null ? serie : null,
      historialEventos: [
        _ev('CREACIÓN DE REQUERIMIENTO — MANTENIMIENTO INTERNO', creada, ProcesoAuditoria.recepcion, habilita: const [ProcesoAuditoria.evaluacion]),
        if (evaluada != null) _ev('EVALUACIÓN TÉCNICA', evaluada, ProcesoAuditoria.evaluacion, habilita: const [ProcesoAuditoria.taller]),
        if (fin != null) _ev('TALLER: EVIDENCIA REGISTRADA. MANTENIMIENTO INTERNO FINALIZADO.', fin, ProcesoAuditoria.taller),
        ...extra,
      ],
      tipoRequerimiento: TipoRequerimiento.mantenimientoInterno,
      lugarAtencion: LugarAtencion.noAplica,
      esRegistroCompleto: true,
      evaluacionTecnica: actividades.isEmpty && horas == null
          ? null
          : EvaluacionTecnicaEntity(
              observacion: 'x', urlsAdjuntosPdf: const [],
              totalHorasHombre: horas,
              actividades: [
                for (final (c, n) in actividades) ActividadRegistradaEntity(codigo: c, nombre: n, horasHombre: 1, observacion: ''),
              ],
            ),
      itemsDespachoBodega: items,
      mantenimientoInterno: MantenimientoInternoEntity(
        tipoMantenimiento: preventivo ? TipoMantenimiento.preventivo : TipoMantenimiento.correctivo,
        tipoActivo: tipo,
        placa: placa,
      ),
    );
