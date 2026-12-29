// lib/features/maquinaria/domain/services/checklist_maquinaria_service.dart
//
// Qué secciones e ítems del checklist aplican a un movimiento según sus
// activos y las capacidades de la máquina (blueprint 1a, sección 3). Servicio
// puro Dart: sin Flutter ni Firebase.

import 'package:equatable/equatable.dart';

import '../entities/activos_viaje.dart';
import '../entities/definicion_item.dart';
import '../entities/seccion_checklist.dart';
import 'capacidades_maquinaria_service.dart';
import 'checklist_maquinaria_catalogo.dart';

/// Sección del checklist que aplica al movimiento, con sus ítems ya filtrados.
class SeccionAplicable extends Equatable {
  final SeccionChecklist seccion;
  final List<DefinicionItem> items;

  const SeccionAplicable({required this.seccion, required this.items});

  @override
  List<Object?> get props => [seccion, items];
}

class ChecklistMaquinariaService {
  /// Secciones que aplican, en el orden fijo del catálogo.
  static List<SeccionAplicable> seccionesAplicables(
    ActivosViaje a,
    CapacidadesPorSerie caps,
  ) {
    final secciones = <SeccionAplicable>[];
    for (final seccion in SeccionChecklist.values) {
      if (!_aplicaSeccion(seccion, a)) continue;
      final items = [
        for (final item in ChecklistMaquinariaCatalogo.items)
          if (item.seccion == seccion && _aplicaItem(item, a, caps)) item,
      ];
      if (items.isEmpty) continue;
      secciones.add(SeccionAplicable(seccion: seccion, items: items));
    }
    return secciones;
  }

  /// Ítems obligatorios de las secciones aplicables, en orden.
  static List<DefinicionItem> obligatoriosAplicables(
    ActivosViaje a,
    CapacidadesPorSerie caps,
  ) {
    return [
      for (final s in seccionesAplicables(a, caps))
        for (final item in s.items)
          if (item.obligatorio) item,
    ];
  }

  /// La sección de la máquina solo aplica si hay máquina; la del caracol, si hay
  /// caracol; la del contador, si hay contador; los accesorios siempre.
  static bool _aplicaSeccion(SeccionChecklist seccion, ActivosViaje a) =>
      switch (seccion.origen) {
        OrigenSeccion.maquina => a.tieneMaquina,
        OrigenSeccion.caracol => a.tieneCaracol,
        OrigenSeccion.contador => a.tieneContador,
        OrigenSeccion.kit => true,
      };

  /// Un ítem sin capacidad requerida aplica siempre; con ella, solo si la
  /// máquina la tiene.
  static bool _aplicaItem(DefinicionItem item, ActivosViaje a, CapacidadesPorSerie caps) {
    final requiere = item.requiere;
    if (requiere == null) return true;
    final serie = a.serieMaquina;
    return serie != null && CapacidadesMaquinariaService.tiene(caps, serie, requiere);
  }
}
