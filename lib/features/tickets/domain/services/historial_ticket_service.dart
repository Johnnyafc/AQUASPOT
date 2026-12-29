// lib/features/tickets/domain/services/historial_ticket_service.dart
//
// 📜 Reglas puras (sin Flutter ni Firebase) de lo que muestra el HISTORIAL
// de requerimientos (tarjeta y detalle):
//
//   • En el Historial NADIE ve costos (ni Costo U, ni PVP, ni la proforma),
//     sea cual sea el equipo o el tipo de requerimiento. Por eso este
//     servicio solo entrega código, descripción y cantidad.
//   • Venta de Repuesto: los repuestos que pidió el cliente
//     (`lineasRepuestoVenta`).
//   • OT de mantenimiento interno: los repuestos de su Evaluación Técnica
//     (`evaluacionTecnica.repuestosTaller`).
//   • El resto de requerimientos: no lista repuestos aquí.
//   • "Cambios de materiales": sin los cambios de precio (llevan costos).

import '../../../../core/enum/ticket_enums.dart';
import '../entities/cambio_material_entity.dart';
import '../entities/linea_repuesto_venta_entity.dart';
import '../entities/ticket_entity.dart';

/// Un repuesto tal como se muestra en el Historial (sin costos).
class RepuestoHistorial {
  final String codigo;
  final String descripcion;
  final String cantidad; // ya formateada con su unidad, ej. "2 UNIDAD"
  final String? aviso; // ej. "POR DETERMINAR", "SIN CÓDIGO EN SISTEMA"

  const RepuestoHistorial({
    required this.codigo,
    required this.descripcion,
    required this.cantidad,
    this.aviso,
  });

  /// Línea corta para la tarjeta: "código · descripción · cantidad".
  String get lineaCorta => [
        if (codigo.isNotEmpty) codigo,
        if (descripcion.isNotEmpty) descripcion,
        cantidad,
      ].join(' · ');
}

class HistorialTicketService {
  static const String porDeterminar = 'POR DETERMINAR';
  static const String sinCodigoEnSistema = 'SIN CÓDIGO EN SISTEMA';
  static const String sinCodigo = 'SIN CÓDIGO';

  /// Cuántos repuestos caben en la tarjeta antes de "y N más".
  static const int maximoEnTarjeta = 3;

  /// "2 UNIDAD", "1.5 METRO": sin decimales cuando la cantidad es entera.
  static String cantidadConUnidad(double cantidad, String unidad) {
    final n = cantidad % 1 == 0 ? cantidad.toInt().toString() : cantidad.toStringAsFixed(2);
    final u = unidad.trim();
    return u.isEmpty ? n : '$n $u';
  }

  /// Repuestos que se muestran en el Historial para [t] (lista vacía = no
  /// se muestra la sección). Nunca lleva costos.
  static List<RepuestoHistorial> repuestosSolicitados(TicketEntity t) {
    if (t.tipoRequerimiento == TipoRequerimiento.ventaRepuesto) {
      return [for (final l in t.lineasRepuestoVenta) _desdeLineaVenta(l)];
    }
    if (t.esMantenimientoInterno) {
      return [
        for (final r in t.evaluacionTecnica?.repuestosTaller ?? const [])
          RepuestoHistorial(
            codigo: r.codigo.trim().isEmpty ? sinCodigo : r.codigo.trim(),
            descripcion: r.descripcion.trim(),
            cantidad: cantidadConUnidad(r.cantidad, r.unidad),
          ),
      ];
    }
    return const [];
  }

  static RepuestoHistorial _desdeLineaVenta(LineaRepuestoVentaEntity l) {
    // Aún no la define el técnico: va la descripción que dio el cliente.
    if (l.porDeterminar) {
      final desc = l.descripcionCliente.trim().isNotEmpty ? l.descripcionCliente.trim() : l.descripcion.trim();
      return RepuestoHistorial(
        codigo: porDeterminar,
        descripcion: desc,
        cantidad: cantidadConUnidad(l.cantidad, l.unidad),
        aviso: porDeterminar,
      );
    }
    // No está en el inventario y Costos todavía no crea su código oficial.
    final sinCodigoOficial = !l.existeEnSistema && !l.codigoCreadoPorCostos;
    return RepuestoHistorial(
      codigo: l.codigo.trim().isEmpty ? sinCodigo : l.codigo.trim(),
      descripcion: l.descripcion.trim(),
      cantidad: cantidadConUnidad(l.cantidad, l.unidad),
      aviso: sinCodigoOficial ? sinCodigoEnSistema : null,
    );
  }

  /// "Cambios de materiales" que se ven en el Historial: sin los cambios de
  /// precio (su texto lleva "Costo X → Y · PVP A → B").
  static List<CambioMaterialEntity> cambiosMaterialesSinCostos(List<CambioMaterialEntity> cambios) =>
      cambios.where((c) => c.accion != CambioMaterialEntity.cambioPrecio).toList();

  /// Lo que va en la tarjeta: los primeros [maximoEnTarjeta] y cuántos más hay.
  static ({List<RepuestoHistorial> visibles, int restantes}) paraTarjeta(TicketEntity t) {
    final todos = repuestosSolicitados(t);
    if (todos.length <= maximoEnTarjeta) return (visibles: todos, restantes: 0);
    return (visibles: todos.sublist(0, maximoEnTarjeta), restantes: todos.length - maximoEnTarjeta);
  }
}
