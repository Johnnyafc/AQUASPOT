// test/features/tickets/dashboard_ventas_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/proceso_auditoria.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evento_auditoria_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/linea_repuesto_venta_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/dashboard_ventas_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/periodo_dashboard_service.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/dashboard_ventas_cubit.dart';

final _ahora = DateTime(2026, 12, 20, 12);
DateTime _d(int dia) => DateTime(2026, 12, dia);

final _creada = _ev('CREACIÓN DE REQUERIMIENTO', 1, ProcesoAuditoria.recepcion, [ProcesoAuditoria.comercial]);
EventoAuditoriaEntity _proforma(int dia) =>
    _ev('COTIZACIÓN GENERADA: x', dia, ProcesoAuditoria.comercial, [ProcesoAuditoria.aprobacionCliente]);
EventoAuditoriaEntity _cambios(int dia) =>
    _ev('SOLICITUD DE MODIFICACIÓN: X', dia, ProcesoAuditoria.aprobacionCliente, [ProcesoAuditoria.comercial]);
EventoAuditoriaEntity _acepto(int dia) => _ev('COMERCIAL: CLIENTE ACEPTÓ LA PROFORMA — PASA A COSTOS PARA CREAR 1 CÓDIGO(S) DE REPUESTO', dia,
    ProcesoAuditoria.aprobacionCliente, [ProcesoAuditoria.costos], HitoProceso.avance);
EventoAuditoriaEntity _codigos(int dia) => _ev('COSTOS: 1 CÓDIGO(S) DE REPUESTO CREADO(S) — REGRESA A PROFORMAS ENVIADAS PARA LA OV', dia,
    ProcesoAuditoria.costos, [ProcesoAuditoria.aprobacionCliente]);
EventoAuditoriaEntity _ov(int dia) => _ev('APROBACIÓN COMERCIAL - OV registrada (VENTA DE REPUESTO) — PASA A COMPRAS', dia,
    ProcesoAuditoria.aprobacionCliente, [ProcesoAuditoria.compras]);
EventoAuditoriaEntity _entrega(int dia) => _ev('CARGA DE FACTURA (VENTA) — ENTREGA COMPLETA: FINALIZADO', dia, ProcesoAuditoria.entrega);
EventoAuditoriaEntity _anula(int dia) => _ev('ANULACIÓN DE TICKET', dia, ProcesoAuditoria.otro);

void main() {
  DatosDashboardVentas calc(List<TicketEntity> l, {TipoEquipo? equipo}) =>
      DashboardVentasService.calcular(l, equipo: equipo, ahora: _ahora);

  group('hitoDe', () {
    void caso(String nombre, EstadoTicket estado, List<EventoAuditoriaEntity> ev, HitoVenta esperado) =>
        test(nombre, () => expect(DashboardVentasService.hitoDe(_venta('1', estado, ev)), esperado));

    caso('recién creada', EstadoTicket.comercial, [_creada], HitoVenta.solicitud);
    caso('proforma enviada', EstadoTicket.cotizado, [_creada, _proforma(2)], HitoVenta.proforma);
    caso('pedir cambios no es orden de venta, y la proforma sí se envió', EstadoTicket.comercial,
        [_creada, _proforma(2), _cambios(3)], HitoVenta.proforma);
    caso('aceptó y Costos crea códigos: aún sin orden de venta', EstadoTicket.costos,
        [_creada, _proforma(2), _acepto(3)], HitoVenta.proforma);
    caso('orden de venta', EstadoTicket.compras, [_creada, _proforma(2), _ov(3)], HitoVenta.ordenVenta);
    caso('entregada', EstadoTicket.finalizado, [_creada, _proforma(2), _ov(3), _entrega(5)], HitoVenta.entregada);
    caso('anulada sin proforma', EstadoTicket.anulado, [_creada, _anula(2)], HitoVenta.solicitud);
    caso('anulada con proforma', EstadoTicket.anulado, [_creada, _proforma(2), _anula(3)], HitoVenta.proforma);
    caso('anulada con orden de venta', EstadoTicket.anulado, [_creada, _proforma(2), _ov(3), _anula(4)], HitoVenta.ordenVenta);
  });

  test('embudo y tiempos: las anuladas cuentan en el embudo, no en los tiempos', () {
    final d = calc([
      _venta('1', EstadoTicket.finalizado, [_creada, _proforma(2), _ov(4), _entrega(9)]),
      _venta('2', EstadoTicket.anulado, [_creada, _proforma(11), _anula(19)]),
      _venta('3', EstadoTicket.comercial, [_creada]),
    ]);
    expect((d.solicitudes, d.proformas, d.ordenes, d.entregadas), (3, 2, 1, 1));
    expect(d.porcentajeVenta, 50);
    expect(d.diasHastaEntrega, 8);
    expect(d.esperando, isEmpty);
    // Solo la entregada: cotizar 1 día (la anulada tardó 10).
    expect(d.etapas.firstWhere((e) => e.etapa == 'En cotización').dias, 1);
  });

  test('esperando: días desde la última proforma; fuera las que el cliente ya aceptó', () {
    final d = calc([
      _venta('1', EstadoTicket.cotizado, [_creada, _proforma(2), _cambios(5), _proforma(15)]),
      _venta('2', EstadoTicket.cotizado, [_creada, _proforma(10)], lineas: [_linea('R1', 1), _linea('R2', 1)]),
      _venta('3', EstadoTicket.cotizado, [_creada, _proforma(2), _acepto(3), _codigos(4)]),
      _venta('4', EstadoTicket.cotizado, [_creada, _proforma(2), _acepto(3), _codigos(4), _cambios(5), _proforma(6)]),
    ]);
    expect(d.esperando.map((e) => (e.id, e.dias, e.repuesto)), [('4', 14, ''), ('2', 10, 'Rep R1 y 1 más'), ('1', 5, '')]);
    expect(d.proformas, 4);
  });

  test('repuestos y stock: por código o descripción; sin stock revisado no se inventa', () {
    final d = calc([
      _venta('1', EstadoTicket.comercial, [_creada], lineas: [_linea('R1', 2, stock: 0), _linea('r1', 1, stock: 0)]),
      _venta('2', EstadoTicket.comercial, [_creada], lineas: [_linea('R1', 1, stock: 5), _linea('', 4, nombre: 'Hélice')]),
      _venta('3', EstadoTicket.comercial, [_creada], lineas: [_linea('', 1, nombre: 'helice')]),
    ]);
    expect(d.repuestos.map((r) => (r.nombre, r.pedidos, r.unidades, r.sinStock)), [('Hélice', 2, 5, null), ('Rep R1', 2, 4, 1)]);
    expect((d.sinStock, d.conStockRevisado, d.porcentajeSinStock), (1, 2, 50));
  });

  test('clientes, meses y filtro de equipo', () {
    final l = [
      _venta('1', EstadoTicket.compras, [_creada, _proforma(2), _ov(3)], cliente: 'Uno'),
      _venta('2', EstadoTicket.comercial, [_creada], cliente: 'UNO '),
      _venta('3', EstadoTicket.comercial, [_creada], cliente: 'Dos', equipo: TipoEquipo.Contador),
    ];
    final d = calc(l);
    expect(d.clientes.map((c) => (c.cliente, c.ordenes, c.solicitudes)), [('Uno', 1, 2), ('Dos', 0, 1)]);
    expect((d.porMes.last.primero, d.porMes.last.segundo, d.porMes.length), (3, 1, 12));
    expect(calc(l, equipo: TipoEquipo.Contador).solicitudes, 1);
    final cubit = DashboardVentasCubit(l, ahora: _ahora)..elegirEquipo(TipoEquipo.Contador);
    cubit.elegirPeriodo(PeriodoDashboard.todo);
    expect((cubit.state.equipo, cubit.state.datos.solicitudes, cubit.state.datos.porMes.length), (TipoEquipo.Contador, 1, 1));
    cubit.close();
  });

  test('sin ventas: todo sin dato', () {
    final d = calc(const []);
    expect([d.porcentajeVenta, d.porcentajeSinStock, d.diasHastaEntrega], [null, null, null]);
    expect(d.porMes, isEmpty);
  });
}

EventoAuditoriaEntity _ev(String accion, int dia, ProcesoAuditoria p,
        [List<ProcesoAuditoria> habilita = const [], HitoProceso hito = HitoProceso.fin]) =>
    EventoAuditoriaEntity(accion: accion, usuarioNombre: 'u', usuarioRol: 'ADMIN', timestamp: _d(dia), proceso: p, hito: hito, habilita: habilita);

LineaRepuestoVentaEntity _linea(String codigo, double cantidad, {double? stock, String? nombre}) => LineaRepuestoVentaEntity(
    codigo: codigo, descripcion: nombre ?? 'Rep $codigo', unidad: 'UNIDAD', cantidad: cantidad, stockDisponibleAlEvaluar: stock);

TicketEntity _venta(String id, EstadoTicket estado, List<EventoAuditoriaEntity> eventos,
        {String cliente = 'Uno', TipoEquipo equipo = TipoEquipo.Caracol, List<LineaRepuestoVentaEntity> lineas = const []}) =>
    TicketEntity(
      id: id,
      estadoActual: estado,
      sede: Sede.DURAN,
      clienteId: cliente,
      campamento: 'x',
      nombreContacto: 'x',
      emailContacto: 'x@x.com',
      telefonoContacto: '1',
      equipoDetalle: 'x',
      accesoriosRecibidos: const {},
      equipo: equipo,
      fallaReportada: 'x',
      numeroSerie: 'x',
      historialEventos: eventos,
      tipoRequerimiento: TipoRequerimiento.ventaRepuesto,
      lugarAtencion: LugarAtencion.taller,
      esRegistroCompleto: true,
      lineasRepuestoVenta: lineas,
    );
