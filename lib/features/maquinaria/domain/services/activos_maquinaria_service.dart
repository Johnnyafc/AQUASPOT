// lib/features/maquinaria/domain/services/activos_maquinaria_service.dart
//
// Lista de series disponibles por tipo de activo para el formulario de
// maquinaria: máquinas (cosechadora y bomba de transferencia), caracoles y
// contadores. Sin vacíos ni repetidos (ignora mayúsculas). Servicio puro Dart.

import 'package:aquaspot_postventa/features/tickets/domain/entities/mantenimiento_interno_entity.dart'
    show TipoActivoMantenimiento;
import 'package:aquaspot_postventa/features/tickets/domain/services/formulario_mantenimiento_service.dart'
    show CatalogoActivos;

class ActivosMaquinariaService {
  /// Series de cosechadora y de bomba de transferencia, unidas.
  static List<String> maquinas(CatalogoActivos c) {
    return _sinVaciosNiRepetidos([
      ...?c[TipoActivoMantenimiento.cosechadora],
      ...?c[TipoActivoMantenimiento.bombaTransferencia],
    ]);
  }

  /// Series de caracol.
  static List<String> caracoles(CatalogoActivos c) {
    return _sinVaciosNiRepetidos(c[TipoActivoMantenimiento.caracol] ?? const <String>[]);
  }

  /// Series de contador.
  static List<String> contadores(CatalogoActivos c) {
    return _sinVaciosNiRepetidos(c[TipoActivoMantenimiento.contador] ?? const <String>[]);
  }

  /// Quita espacios, vacíos y repetidos (sin importar mayúsculas). Conserva el
  /// orden de aparición y la primera grafía.
  static List<String> _sinVaciosNiRepetidos(Iterable<String> series) {
    final vistas = <String>{};
    final resultado = <String>[];
    for (final serie in series) {
      final limpia = serie.trim();
      if (limpia.isEmpty) continue;
      if (vistas.add(limpia.toUpperCase())) resultado.add(limpia);
    }
    return resultado;
  }
}
