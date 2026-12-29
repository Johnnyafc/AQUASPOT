// lib/features/tickets/domain/services/origen_inspeccion_service.dart
//
// Reglas puras del origen de inspección de una OT: qué componentes ya están
// reportados, cómo se suman sin repetir vigentes y cómo se dan de baja.
// Sin Flutter ni Firebase.

import '../entities/origen_inspeccion.dart';

class OrigenInspeccionService {
  /// true si el origen trae ese componente (itemId) vigente.
  static bool yaReportado(OrigenInspeccion? o, String itemId) {
    if (o == null) return false;
    return o.componentes.any((c) => c.itemId == itemId && c.estaVigente);
  }

  /// Crea el origen si [actual] es null; si no, suma al final los [nuevos] cuyo
  /// itemId no esté vigente en [actual]. Conserva activoTipo y serie de [actual].
  /// Un mismo itemId repetido dentro de [nuevos] se suma una sola vez.
  static OrigenInspeccion agregarComponentes(
    OrigenInspeccion? actual, {
    required String activoTipo,
    required String serie,
    required List<ComponenteInspeccion> nuevos,
  }) {
    final componentes = [...?actual?.componentes];
    for (final nuevo in nuevos) {
      final yaVigente = componentes.any((c) => c.itemId == nuevo.itemId && c.estaVigente);
      if (!yaVigente) componentes.add(nuevo);
    }
    return OrigenInspeccion(
      activoTipo: actual != null ? actual.activoTipo : activoTipo,
      serie: actual != null ? actual.serie : serie,
      componentes: componentes,
    );
  }

  /// Marca la baja del componente con ese itemId y movimientoId, solo si está
  /// vigente. Si no existe o ya tenía baja, devuelve [o] sin cambios.
  static OrigenInspeccion darDeBaja(
    OrigenInspeccion o, {
    required String itemId,
    required String movimientoId,
    required BajaComponente baja,
  }) {
    final indice = o.componentes.indexWhere(
      (c) => c.itemId == itemId && c.movimientoId == movimientoId && c.estaVigente,
    );
    if (indice < 0) return o;
    final componentes = [...o.componentes];
    componentes[indice] = componentes[indice].copyWith(baja: baja);
    return o.copyWith(componentes: componentes);
  }

  /// Componentes vigentes (sin baja).
  static List<ComponenteInspeccion> vigentes(OrigenInspeccion o) =>
      o.componentes.where((c) => c.estaVigente).toList();

  /// true si hay componentes y ninguno está vigente (false si no hay componentes).
  static bool todosDadosDeBaja(OrigenInspeccion o) =>
      o.componentes.isNotEmpty && o.componentes.every((c) => !c.estaVigente);
}
