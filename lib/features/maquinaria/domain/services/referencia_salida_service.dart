// lib/features/maquinaria/domain/services/referencia_salida_service.dart
//
// Arma la referencia de un retorno: para cada activo elegido toma, de su última
// salida (la que dejó su estado en camaronera), las secciones que le corresponden.
// Los accesorios (kit) no llevan estado de referencia: solo su cantidad.
// Servicio puro Dart.

import '../entities/activos_viaje.dart';
import '../entities/discrepancia_movimiento.dart';
import '../entities/estado_item.dart';
import '../entities/item_inspeccion.dart';
import '../entities/movimiento_maquinaria.dart';
import '../entities/referencia_salida.dart';
import '../entities/seccion_checklist.dart';
import '../entities/tipo_movimiento.dart';
import 'capacidades_maquinaria_service.dart';

/// Activos que pueden salir en una camaronera; cada uno aporta sus propias secciones.
const _origenesActivo = [OrigenSeccion.maquina, OrigenSeccion.caracol, OrigenSeccion.contador];

class ReferenciaSalidaService {
  /// Solo usa salidas (no retornos). Sin salidas encontradas devuelve ReferenciaSalida.vacia.
  static ReferenciaSalida armar(List<MovimientoMaquinaria> salidas, ActivosViaje activos) {
    final candidatas = [
      for (final m in salidas)
        if (m.tipo == TipoMovimiento.salida) m,
    ];
    final items = <String, ItemInspeccion>{};
    final codigos = <String>[];
    final encontradas = <MovimientoMaquinaria>[];

    // Para cada activo elegido: su salida más reciente y solo sus secciones.
    for (final origen in _origenesActivo) {
      final clave = _claveDe(_serieDe(activos, origen));
      if (clave == null) continue;
      final salida = _masReciente([
        for (final m in candidatas)
          if (_claveDe(_serieDe(m.activos, origen)) == clave) m,
      ]);
      if (salida == null) continue;
      encontradas.add(salida);
      _agregarSecciones(items, salida, origen);
      _marcarMalasPorDiscrepancia(items, salida, origen);
      if (!codigos.contains(salida.codigo)) codigos.add(salida.codigo);
    }
    if (encontradas.isEmpty) return ReferenciaSalida.vacia;

    // El kit de accesorios sale de la más reciente de las salidas encontradas.
    final kit = _masReciente(encontradas);
    if (kit != null) _agregarSecciones(items, kit, OrigenSeccion.kit);

    return ReferenciaSalida(items: items, codigos: codigos);
  }

  /// Serie del activo de ese origen; null para el kit (no es un activo).
  static String? _serieDe(ActivosViaje activos, OrigenSeccion origen) => switch (origen) {
        OrigenSeccion.maquina => activos.serieMaquina,
        OrigenSeccion.caracol => activos.serieCaracol,
        OrigenSeccion.contador => activos.serieContador,
        OrigenSeccion.kit => null,
      };

  /// Serie sin espacios sobrantes y en mayúsculas; null si queda vacía.
  static String? _claveDe(String? serie) {
    if (serie == null) return null;
    final clave = CapacidadesMaquinariaService.clave(serie);
    return clave.isEmpty ? null : clave;
  }

  /// La de `creadoEn` más reciente; con empate, la primera de la lista.
  static MovimientoMaquinaria? _masReciente(List<MovimientoMaquinaria> salidas) {
    MovimientoMaquinaria? mejor;
    for (final m in salidas) {
      if (mejor == null || m.creadoEn.isAfter(mejor.creadoEn)) mejor = m;
    }
    return mejor;
  }

  /// Lo que el supervisor validó en la discrepancia de esa salida cuenta como mala para el
  /// retorno: los ítems de las OT validadas de ese activo pasan, como mínimo, a "mal estado
  /// operativo" (si ya estaban peor, se respeta). Las OT rechazadas o pendientes no cambian nada.
  static void _marcarMalasPorDiscrepancia(
    Map<String, ItemInspeccion> items,
    MovimientoMaquinaria salida,
    OrigenSeccion origen,
  ) {
    final d = salida.discrepancia;
    if (d == null) return;
    for (final ot in d.ots) {
      if (ot.estado != EstadoDiscrepancia.validada || ot.activoTipo != origen.name) continue;
      for (final id in ot.itemIds) {
        final item = items[id];
        if (item == null || item.noLleva) continue;
        final actual = item.estado;
        if (actual != null && actual.esHallazgo) continue;
        items[id] = item.copyWith(estado: EstadoItem.malEstadoOperativo);
      }
    }
  }

  /// Copia los ítems de las secciones de la salida que son de ese origen.
  static void _agregarSecciones(
    Map<String, ItemInspeccion> items,
    MovimientoMaquinaria salida,
    OrigenSeccion origen,
  ) {
    for (final seccion in salida.secciones) {
      if (seccion.seccion.origen != origen) continue;
      for (final item in seccion.items) {
        // Los accesorios no tienen la regla de "solo empeorar": sin estado de salida
        // pueden quedar en cualquier estado; solo se conserva su cantidad.
        final referencia = origen == OrigenSeccion.kit ? item.copyWith(quitarEstado: true) : item;
        items.putIfAbsent(item.itemId, () => referencia);
      }
    }
  }
}
