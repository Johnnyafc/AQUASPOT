// lib/features/maquinaria/domain/entities/capacidad_activo.dart
//
// Capacidades que cambian qué ítems y tarjetas del checklist aplican a un
// activo (máquina, caracol o contador). Se configuran por serie.

enum CapacidadActivo {
  /// Sistema de báscula operativa (ítems de báscula).
  bascula,

  /// Sistema neumático (tarjeta completa).
  neumatico,

  /// Caracol de préstamo (CP1 a CP7).
  prestamo,
}

extension CapacidadActivoX on CapacidadActivo {
  /// Texto con el que se guarda en Firestore.
  String get clave => name;

  static CapacidadActivo? desdeTexto(Object? texto) {
    if (texto is! String) return null;
    final t = texto.trim().toLowerCase();
    for (final c in CapacidadActivo.values) {
      if (c.name == t) return c;
    }
    return null;
  }
}
