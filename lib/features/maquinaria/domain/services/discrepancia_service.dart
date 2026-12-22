// lib/features/maquinaria/domain/services/discrepancia_service.dart
//
// Reglas de la discrepancia de recepción. Servicio puro Dart.
// - Se reporta una sola vez por movimiento, y solo mientras la recepción no esté confirmada.
// - Quien reporta elige, entre todo lo revisado en el movimiento, los ítems con los que no
//   está de acuerdo; el mensaje se arma solo con lo elegido.
// - Por cada activo con ítems elegidos nace una OT; los accesorios no generan OT.
// - Mientras quede alguna OT pendiente, la recepción no puede confirmarse.
// - La resuelve el supervisor o el administrador (validar o rechazar, OT por OT o todas).

import '../entities/activos_viaje.dart';
import '../entities/estado_activo.dart';
import '../entities/estado_item.dart';
import '../entities/item_inspeccion.dart';
import '../entities/movimiento_maquinaria.dart';
import '../entities/seccion_checklist.dart';

/// Un ítem revisado en el movimiento, con el activo del que es.
class ItemRevisado {
  /// null = kit de accesorios (no es de un activo).
  final TipoActivoMaquinaria? activo;
  final String serie;
  final SeccionChecklist seccion;
  final ItemInspeccion item;

  const ItemRevisado({
    required this.activo,
    required this.serie,
    required this.seccion,
    required this.item,
  });
}

/// Los ítems elegidos de un mismo activo (para su OT).
class GrupoDiscrepancia {
  final TipoActivoMaquinaria activo;
  final String serie;
  final List<ItemRevisado> items;

  const GrupoDiscrepancia({required this.activo, required this.serie, required this.items});
}

class DiscrepanciaService {
  /// Se puede reportar: recepción sin confirmar y sin discrepancia previa.
  static bool puedeReportar(MovimientoMaquinaria m) =>
      !m.confirmacion.confirmada && m.discrepancia == null;

  /// La recepción espera la decisión del supervisor.
  static bool bloqueaConfirmacion(MovimientoMaquinaria m) =>
      m.discrepancia?.estaPendiente == true;

  /// Solo el supervisor y el administrador resuelven.
  static bool puedeResolver(String rol) {
    final r = rol.trim().toLowerCase();
    return r == 'admin' || r == 'supervisor';
  }

  /// Todo lo revisado en el movimiento, en el orden de sus secciones. Los ítems de un
  /// activo sin serie se omiten (no hay a quién ponerle la OT).
  static List<ItemRevisado> itemsRevisados(MovimientoMaquinaria m) {
    final lista = <ItemRevisado>[];
    for (final seccion in m.secciones) {
      final activo = _activoDe(seccion.seccion.origen);
      var serie = '';
      if (activo != null) {
        serie = (_serieDe(m.activos, activo) ?? '').trim();
        if (serie.isEmpty) continue;
      }
      for (final item in seccion.items) {
        lista.add(ItemRevisado(
          activo: activo,
          serie: serie,
          seccion: seccion.seccion,
          item: item,
        ));
      }
    }
    return lista;
  }

  /// Un grupo por activo con ítems elegidos (máquina, caracol, contador); sin accesorios.
  static List<GrupoDiscrepancia> grupos(MovimientoMaquinaria m, Set<String> itemIds) {
    final elegidos = [
      for (final r in itemsRevisados(m))
        if (itemIds.contains(r.item.itemId)) r,
    ];
    return [
      for (final activo in TipoActivoMaquinaria.values)
        if (elegidos.any((r) => r.activo == activo))
          GrupoDiscrepancia(
            activo: activo,
            serie: elegidos.firstWhere((r) => r.activo == activo).serie,
            items: [for (final r in elegidos) if (r.activo == activo) r],
          ),
    ];
  }

  /// Accesorios elegidos (no generan OT).
  static List<ItemRevisado> accesoriosElegidos(MovimientoMaquinaria m, Set<String> itemIds) => [
        for (final r in itemsRevisados(m))
          if (r.activo == null && itemIds.contains(r.item.itemId)) r,
      ];

  /// Mensaje automático con lo elegido: una línea por activo y una de accesorios.
  static String mensaje(MovimientoMaquinaria m, Set<String> itemIds) {
    final lineas = <String>[
      for (final g in grupos(m, itemIds))
        '${etiquetaActivo(g.activo)} ${g.serie}: ${g.items.map(_textoItem).join('; ')}.',
    ];
    final accesorios = accesoriosElegidos(m, itemIds);
    if (accesorios.isNotEmpty) {
      lineas.add('Accesorios: ${accesorios.map(_textoItem).join('; ')}.');
    }
    return lineas.join('\n');
  }

  /// Texto de un ítem elegido: nombre (sección) y cómo quedó lo registrado.
  static String _textoItem(ItemRevisado r) {
    final i = r.item;
    final String estado;
    if (i.noLleva) {
      estado = 'No lleva';
    } else {
      final base = i.estado?.etiqueta ?? 'Sin revisar';
      estado = i.cantidad != null ? '$base, cantidad ${i.cantidad}' : base;
    }
    return '${i.nombre} (${r.seccion.etiqueta}) — registrado: $estado';
  }

  static String etiquetaActivo(TipoActivoMaquinaria a) => switch (a) {
        TipoActivoMaquinaria.maquina => 'Máquina',
        TipoActivoMaquinaria.caracol => 'Caracol',
        TipoActivoMaquinaria.contador => 'Contador',
      };

  /// Errores del reporte (vacía = válido).
  static List<String> validarReporte({
    required String observacion,
    required int cantidadFotos,
    required int cantidadItems,
  }) =>
      [
        if (cantidadItems < 1) 'Elige al menos un ítem con el que no estás de acuerdo.',
        if (observacion.trim().isEmpty) 'Escribe la observación.',
        if (cantidadFotos < 1) 'Agrega al menos una foto.',
      ];

  /// Lo que quien reporta escribió de más: el mensaje sin las líneas que armó la app. Así
  /// cada OT lleva solo lo de su activo y no las líneas de los demás.
  static String observacionPropia(
    MovimientoMaquinaria m,
    Set<String> itemIds,
    String observacion,
  ) {
    final automaticas = mensaje(m, itemIds).split('\n').map((l) => l.trim()).toSet();
    return [
      for (final linea in observacion.split('\n'))
        if (linea.trim().isNotEmpty && !automaticas.contains(linea.trim())) linea.trim(),
    ].join(' ');
  }

  /// Texto de detalle de la OT de un activo: solo lo elegido de ese activo, más lo que
  /// quien reporta escribió de más ([observacion] vacía = nada más).
  static String detalleOt({
    required String codigoMovimiento,
    required String observacion,
    required String porNombre,
    GrupoDiscrepancia? grupo,
  }) {
    final propios = grupo == null ? '' : '${grupo.items.map(_textoItem).join('; ')}.';
    final extra = observacion.trim();
    return 'DISCREPANCIA EN LA RECEPCIÓN $codigoMovimiento (reportada por $porNombre): '
        '$propios${propios.isNotEmpty && extra.isNotEmpty ? ' ' : ''}$extra';
  }

  static TipoActivoMaquinaria? _activoDe(OrigenSeccion origen) => switch (origen) {
        OrigenSeccion.maquina => TipoActivoMaquinaria.maquina,
        OrigenSeccion.caracol => TipoActivoMaquinaria.caracol,
        OrigenSeccion.contador => TipoActivoMaquinaria.contador,
        OrigenSeccion.kit => null,
      };

  static String? _serieDe(ActivosViaje activos, TipoActivoMaquinaria activo) => switch (activo) {
        TipoActivoMaquinaria.maquina => activos.serieMaquina,
        TipoActivoMaquinaria.caracol => activos.serieCaracol,
        TipoActivoMaquinaria.contador => activos.serieContador,
      };
}
