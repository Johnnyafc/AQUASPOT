// lib/features/tickets/domain/services/dashboard_ventas_service.dart
//
// 🛒 Números del dashboard de Venta de repuestos. El embudo mide los hitos que
// cada venta ALCANZÓ (auditoría), no solo su estado actual. Las anuladas
// cuentan hasta donde llegaron, pero no en "esperando al cliente" ni en tiempos.

import '../../../../core/enum/proceso_auditoria.dart';
import '../../../../core/enum/ticket_enums.dart';
import '../entities/evento_auditoria_entity.dart';
import '../entities/linea_repuesto_venta_entity.dart';
import '../entities/ticket_entity.dart';
import 'analisis_tiempos_dashboard_service.dart';
import 'flujo_venta_repuesto_service.dart';
import 'periodo_dashboard_service.dart';

/// Hasta dónde llegó la venta, en orden.
enum HitoVenta { solicitud, proforma, ordenVenta, entregada }

class EsperaClienteDash {
  final String id;
  final String cliente;
  final String repuesto;

  /// Días desde la última proforma enviada; null si no consta la fecha.
  final int? dias;
  const EsperaClienteDash(this.id, this.cliente, this.repuesto, this.dias);
}

class RepuestoPedidoDash {
  final String nombre;
  final int pedidos;
  final double unidades;

  /// null = nunca se revisó su stock.
  final int? sinStock;
  const RepuestoPedidoDash(this.nombre, this.pedidos, this.unidades, this.sinStock);
}

class ClienteVentasDash {
  final String cliente;
  final int ordenes;
  final int solicitudes;
  const ClienteVentasDash(this.cliente, this.ordenes, this.solicitudes);
}

class DatosDashboardVentas {
  final int solicitudes;
  final int proformas;
  final int ordenes;
  final int entregadas;
  final double? diasHastaEntrega;
  final int entregasMedidas;
  final int sinStock;
  final int conStockRevisado;
  final List<EsperaClienteDash> esperando;
  final List<EtapaPromedio> etapas;
  final List<RepuestoPedidoDash> repuestos;
  final List<ClienteVentasDash> clientes;
  final List<ParMensual> porMes;

  const DatosDashboardVentas({
    required this.solicitudes,
    required this.proformas,
    required this.ordenes,
    required this.entregadas,
    required this.diasHastaEntrega,
    required this.entregasMedidas,
    required this.sinStock,
    required this.conStockRevisado,
    required this.esperando,
    required this.etapas,
    required this.repuestos,
    required this.clientes,
    required this.porMes,
  });

  double? get porcentajeVenta => proformas == 0 ? null : ordenes * 100 / proformas;
  double? get porcentajeSinStock => conStockRevisado == 0 ? null : sinStock * 100 / conStockRevisado;
}

class DashboardVentasService {
  DashboardVentasService._();

  /// En una venta, Costos va ANTES de la orden de venta (crea códigos).
  static const Set<EstadoTicket> _trasOrdenDeVenta = {
    EstadoTicket.compras, EstadoTicket.bodega, EstadoTicket.procesoTrabajo,
    EstadoTicket.validacionFacturacion, EstadoTicket.entrega,
  };

  static DatosDashboardVentas calcular(
    Iterable<TicketEntity> tickets, {
    TipoEquipo? equipo,
    PeriodoDashboard periodo = PeriodoDashboard.doce,
    required DateTime ahora,
  }) {
    final ventas = [
      for (final t in tickets)
        if (FlujoVentaRepuestoService.esVenta(t) &&
            (equipo == null || t.equipo == equipo) &&
            PeriodoDashboardService.entra(PeriodoDashboardService.creacion(t), periodo, ahora))
          (t: t, creada: PeriodoDashboardService.creacion(t), hito: hitoDe(t)),
    ];
    int llegaron(HitoVenta h) => ventas.where((v) => v.hito.index >= h.index).length;

    final hastaEntrega = [
      for (final v in ventas)
        if (v.t.estadoActual == EstadoTicket.finalizado && v.creada != null)
          PeriodoDashboardService.dias(
            v.creada!,
            AnalisisTiemposDashboardService.fechaFin(v.t.estadoActual, v.t.historialEventos)!,
          ),
    ];
    final revisadas = ventas.where((v) => v.t.lineasRepuestoVenta.any(_stockRevisado));

    return DatosDashboardVentas(
      solicitudes: ventas.length,
      proformas: llegaron(HitoVenta.proforma),
      ordenes: llegaron(HitoVenta.ordenVenta),
      entregadas: llegaron(HitoVenta.entregada),
      diasHastaEntrega: PeriodoDashboardService.promedio(hastaEntrega),
      entregasMedidas: hastaEntrega.length,
      sinStock: revisadas.where((v) => v.t.lineasRepuestoVenta.any(_sinStock)).length,
      conStockRevisado: revisadas.length,
      esperando: _esperando(ventas.map((v) => v.t), ahora),
      etapas: PeriodoDashboardService.porEtapa(
          ventas.where((v) => v.t.estadoActual != EstadoTicket.anulado).map((v) => v.t)),
      repuestos: _repuestos(ventas.map((v) => v.t)),
      clientes: _clientes(ventas.map((v) => (v.t.clienteId, v.hito.index >= HitoVenta.ordenVenta.index))),
      porMes: PeriodoDashboardService.porMes(
        primeros: ventas.map((v) => v.creada).nonNulls,
        segundos: ventas.where((v) => v.hito.index >= HitoVenta.ordenVenta.index).map((v) => v.creada).nonNulls,
        periodo: periodo,
        ahora: ahora,
      ),
    );
  }

  /// Último hito alcanzado. Pedir cambios a la proforma o aceptar para crear
  /// códigos NO es una orden de venta, aunque usen el mismo proceso.
  static HitoVenta hitoDe(TicketEntity t) {
    if (t.estadoActual == EstadoTicket.finalizado) return HitoVenta.entregada;
    if (_trasOrdenDeVenta.contains(t.estadoActual) || t.historialEventos.any(_esOrdenDeVenta)) {
      return HitoVenta.ordenVenta;
    }
    if (t.estadoActual == EstadoTicket.cotizado || t.historialEventos.any(_esEnvioDeProforma)) {
      return HitoVenta.proforma;
    }
    return HitoVenta.solicitud;
  }

  static bool _esOrdenDeVenta(EventoAuditoriaEntity e) => e.accion.toUpperCase().startsWith('APROBACIÓN COMERCIAL');

  /// Comercial envía la proforma. Cuando Costos termina de crear códigos
  /// también habilita la espera del cliente, pero no es un envío nuevo.
  static bool _esEnvioDeProforma(EventoAuditoriaEntity e) {
    if (e.proceso == ProcesoAuditoria.costos) return false;
    final a = e.accion.toUpperCase();
    return e.habilita.contains(ProcesoAuditoria.aprobacionCliente) ||
        a.startsWith('COTIZACIÓN GENERADA') ||
        a.startsWith('COMERCIAL: COTIZACIÓN MODIFICADA');
  }

  static List<EsperaClienteDash> _esperando(Iterable<TicketEntity> ventas, DateTime ahora) {
    final lista = <EsperaClienteDash>[];
    for (final t in ventas) {
      if (t.estadoActual != EstadoTicket.cotizado) continue;
      final eventos = PeriodoDashboardService.eventosEnOrden(t);
      final envio = eventos.lastIndexWhere(_esEnvioDeProforma);
      // Ya aceptó: solo falta registrar la orden de venta.
      if (eventos.skip(envio + 1).any((e) => e.accion.toUpperCase().contains('CLIENTE ACEPTÓ'))) continue;
      final nombres = t.lineasRepuestoVenta.map(_nombre).where((n) => n.isNotEmpty).toList();
      lista.add(EsperaClienteDash(
        t.id,
        t.clienteId.trim(),
        nombres.isEmpty ? '' : (nombres.length == 1 ? nombres.first : '${nombres.first} y ${nombres.length - 1} más'),
        envio < 0 ? null : ahora.difference(eventos[envio].timestamp).inDays,
      ));
    }
    return lista
      ..sort((a, b) {
        final c = (b.dias ?? -1).compareTo(a.dias ?? -1);
        return c != 0 ? c : a.id.compareTo(b.id);
      });
  }

  static String _nombre(LineaRepuestoVentaEntity l) {
    final n = l.descripcionVisible.trim();
    return n.isEmpty ? l.codigo.trim() : n;
  }

  static bool _stockRevisado(LineaRepuestoVentaEntity l) => l.stockDisponibleAlEvaluar != null;
  static bool _sinStock(LineaRepuestoVentaEntity l) => _stockRevisado(l) && !l.tieneStockSuficiente;

  static List<RepuestoPedidoDash> _repuestos(Iterable<TicketEntity> ventas) {
    final nombres = <String, String>{};
    final pedidos = <String, int>{};
    final unidades = <String, double>{};
    final faltas = <String, int>{};
    for (final t in ventas) {
      final vistos = <String>{};
      final faltaron = <String>{};
      for (final l in t.lineasRepuestoVenta) {
        final clave = PeriodoDashboardService.claveDe(l.codigo, l.descripcionVisible);
        if (clave == null) continue;
        nombres.putIfAbsent(clave, () => _nombre(l));
        unidades[clave] = (unidades[clave] ?? 0) + l.cantidad;
        if (vistos.add(clave)) pedidos[clave] = (pedidos[clave] ?? 0) + 1;
        if (!_stockRevisado(l)) continue;
        faltas.putIfAbsent(clave, () => 0);
        if (_sinStock(l) && faltaron.add(clave)) faltas[clave] = faltas[clave]! + 1;
      }
    }
    return [
      for (final c in pedidos.keys) RepuestoPedidoDash(nombres[c]!, pedidos[c]!, unidades[c]!, faltas[c]),
    ]..sort((a, b) {
        final p = b.pedidos.compareTo(a.pedidos);
        if (p != 0) return p;
        final u = b.unidades.compareTo(a.unidades);
        return u != 0 ? u : a.nombre.compareTo(b.nombre);
      });
  }

  static List<ClienteVentasDash> _clientes(Iterable<(String, bool)> ventas) {
    final nombres = <String, String>{};
    final cuentas = <String, (int, int)>{};
    for (final (cliente, conOrden) in ventas) {
      final clave = PeriodoDashboardService.clave(cliente);
      if (clave.isEmpty) continue;
      nombres.putIfAbsent(clave, () => cliente.trim());
      final (o, s) = cuentas[clave] ?? (0, 0);
      cuentas[clave] = (o + (conOrden ? 1 : 0), s + 1);
    }
    return [for (final e in cuentas.entries) ClienteVentasDash(nombres[e.key]!, e.value.$1, e.value.$2)]
      ..sort((a, b) {
        final o = b.ordenes.compareTo(a.ordenes);
        if (o != 0) return o;
        final s = b.solicitudes.compareTo(a.solicitudes);
        return s != 0 ? s : a.cliente.compareTo(b.cliente);
      });
  }
}
